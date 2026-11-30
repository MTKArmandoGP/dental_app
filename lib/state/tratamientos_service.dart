import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/formato.dart';
import '../data/models/cobros.dart';
import '../data/models/expediente.dart';
import 'base_providers.dart';
import 'cobros_provider.dart';
import 'expediente_provider.dart';
import 'inventario_provider.dart';
import 'mensajes_provider.dart';
import 'pacientes_provider.dart';

class ResultadoSesion {
  const ResultadoSesion({required this.monto, required this.sesion, required this.totalSesiones});
  final double monto;
  final int sesion;
  final int totalSesiones;
  bool get terminada => sesion == totalSesiones;
}

/// Reparte el precio entre sesiones; la última absorbe el redondeo (igual que la base).
double montoSesion({required double total, required int sesion, required int totalSesiones}) {
  final base = (total / totalSesiones * 100).round() / 100;
  if (sesion < totalSesiones) return base;
  return ((total - base * (totalSesiones - 1)) * 100).round() / 100;
}

/// Equivale a dental.registrar_sesion(): cargo + materiales + comisión + avance del plan.
class TratamientosService {
  TratamientosService(this.ref);
  final Ref ref;

  ResultadoSesion registrarSesion({required String planId, required String partidaId, bool enviarIndicaciones = true}) {
    final planes = ref.read(planesProvider.notifier);
    final plan = planes.porId(planId);
    if (plan == null) throw const ErrorExpediente('Plan no encontrado');
    if (plan.estado == EstadoPlan.rechazado || plan.estado == EstadoPlan.terminado) {
      throw ErrorExpediente('El plan está ${plan.estado.etiqueta.toLowerCase()}');
    }
    final partida = plan.partidas.firstWhere((p) => p.id == partidaId,
        orElse: () => throw const ErrorExpediente('Tratamiento no encontrado en el plan'));
    if (!partida.abierta) throw ErrorExpediente('El tratamiento ya está ${partida.estado.etiqueta.toLowerCase()}');

    final cat = ref.read(catalogoProvider);
    final tratamiento = cat.tratamiento(partida.tratamientoId);
    if (tratamiento == null) throw const ErrorExpediente('Tratamiento sin catálogo');

    final sesion = partida.sesionesRealizadas + 1;
    final monto = montoSesion(total: partida.total, sesion: sesion, totalSesiones: partida.sesionesTotales);
    final concepto = '${tratamiento.nombre}${partida.pieza != null ? ' pieza ${partida.pieza}' : ''}'
        '${partida.sesionesTotales > 1 ? ' (sesión $sesion/${partida.sesionesTotales})' : ''}';
    final doctorId = partida.doctorId ?? plan.doctorId;

    // 1. Cargo al paciente
    final cargo = ref.read(cobrosProvider.notifier).agregarCargo(
          pacienteId: plan.pacienteId,
          concepto: concepto,
          importe: monto,
          partidaId: partida.id,
          doctorId: doctorId,
        );

    // 2. Comisión del doctor
    final doctor = cat.doctor(doctorId);
    if (doctor != null && doctor.comisionPorcentaje > 0) {
      ref.read(cobrosProvider.notifier).agregarComision(Comision(
            doctorId: doctor.id,
            cargoId: cargo.id,
            base: monto,
            monto: (monto * doctor.comisionPorcentaje).round() / 100,
          ));
    }

    // 3. Materiales (FEFO)
    final paciente = ref.read(pacientesProvider.notifier).porId(plan.pacienteId);
    if (tratamiento.materiales.isNotEmpty) {
      ref.read(inventarioProvider.notifier).consumir(tratamiento.materiales, '$concepto · ${paciente?.nombreCorto ?? ''}');
    }

    // 4. Avance de la partida y del plan
    final terminada = sesion == partida.sesionesTotales;
    final partidas = [
      for (final p in plan.partidas)
        p.id == partida.id
            ? p.copyWith(sesionesRealizadas: sesion, estado: terminada ? EstadoPartida.realizado : EstadoPartida.enProceso)
            : p,
    ];
    final quedanAbiertas = partidas.any((p) => p.abierta);
    planes.reemplazar(plan.copyWith(partidas: partidas, estado: quedanAbiertas ? EstadoPlan.enCurso : EstadoPlan.terminado));

    // 5. Odontograma: lo planificado en esa pieza pasa a realizado
    if (terminada && partida.pieza != null) {
      ref.read(odontogramaProvider.notifier).marcarRealizado(plan.pacienteId, partida.pieza!, null);
    }

    // 6. Indicaciones postoperatorias por WhatsApp
    final indicaciones = tratamiento.indicacionesPost;
    if (enviarIndicaciones && indicaciones != null && paciente != null && paciente.puedeRecibirWhatsapp) {
      ref.read(conversacionesProvider.notifier).registrarEnvio(
            telefono: paciente.telefonoNotificaciones!,
            nombre: paciente.nombreCorto,
            pacienteId: paciente.id,
            texto: 'Hola ${paciente.nombre}, te compartimos las indicaciones después de tu '
                '${tratamiento.nombre.toLowerCase()}: $indicaciones',
          );
    }

    return ResultadoSesion(monto: monto, sesion: sesion, totalSesiones: partida.sesionesTotales);
  }

  /// Texto del presupuesto que se envía por WhatsApp.
  String textoPresupuesto(PlanTratamiento plan) {
    final cat = ref.read(catalogoProvider);
    final lineas = plan.partidas.where((p) => p.estado != EstadoPartida.cancelado).map((p) {
      final t = cat.tratamiento(p.tratamientoId);
      return '• ${t?.nombre ?? ''}${p.pieza != null ? ' (${p.pieza})' : ''}: ${moneda(p.total)}';
    }).join('\n');
    return 'Presupuesto #P-${plan.folio.toString().padLeft(4, '0')}\n$lineas\nTotal: ${moneda(plan.total)}'
        '${plan.vigenciaHasta != null ? '\nVigente hasta el ${fechaCorta(plan.vigenciaHasta!)}' : ''}';
  }
}

final tratamientosServiceProvider = Provider<TratamientosService>((ref) => TratamientosService(ref));
