import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/formato.dart';
import '../core/utils/ids.dart';
import '../data/models/catalogo.dart';
import '../data/models/cita.dart';
import '../data/models/mensajes.dart';
import '../data/models/paciente.dart';
import 'avisos_provider.dart';
import 'base_providers.dart';
import 'mensajes_provider.dart';
import 'pacientes_provider.dart';

class ErrorAgenda implements Exception {
  const ErrorAgenda(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

/// Agenda del consultorio.
/// Con la API: GET /citas, POST /citas, POST /citas/{id}/estado, GET /disponibilidad
/// y WS /ws/agenda para cambios en vivo (confirmaciones de WhatsApp).
class CitasNotifier extends Notifier<List<Cita>> {
  final _temporizadores = <Timer>[];

  @override
  List<Cita> build() {
    ref.onDispose(() {
      for (final t in _temporizadores) {
        t.cancel();
      }
    });
    return ref.read(datosDemoProvider).citas;
  }

  Cita? porId(String? id) {
    for (final c in state) {
      if (c.id == id) return c;
    }
    return null;
  }

  String get _usuario => ref.read(sesionProvider)?.usuario.nombre ?? 'Sistema';

  /// Valida traslapes de doctor y sillón (la base lo garantiza con EXCLUDE USING gist).
  String? validarTraslape({
    required String doctorId,
    String? sillonId,
    required DateTime inicio,
    required DateTime fin,
    String? ignorarId,
  }) {
    for (final c in state) {
      if (c.id == ignorarId || !c.estado.ocupaHorario || !c.traslapa(inicio, fin)) continue;
      if (c.doctorId == doctorId) return 'El doctor ya tiene una cita de ${hora(c.inicio)} a ${hora(c.fin)}';
      if (sillonId != null && c.sillonId == sillonId) {
        return 'El sillón está ocupado de ${hora(c.inicio)} a ${hora(c.fin)}';
      }
    }
    return null;
  }

  Cita crear({
    required String pacienteId,
    required String doctorId,
    String? sillonId,
    String? tratamientoId,
    String? motivo,
    required DateTime inicio,
    required int duracionMin,
    OrigenCita origen = OrigenCita.app,
    bool enviarConfirmacion = true,
    String? notas,
    String? citaOrigenId,
  }) {
    final fin = inicio.add(Duration(minutes: duracionMin));
    final error =
        validarTraslape(doctorId: doctorId, sillonId: sillonId, inicio: inicio, fin: fin, ignorarId: citaOrigenId);
    if (error != null) throw ErrorAgenda(error);

    final nueva = Cita(
      id: nuevoId('c'),
      pacienteId: pacienteId,
      doctorId: doctorId,
      sillonId: sillonId,
      tratamientoId: tratamientoId,
      motivo: motivo,
      inicio: inicio,
      fin: fin,
      origen: origen,
      notas: notas,
      citaOrigenId: citaOrigenId,
      historial: [EventoCita(fecha: DateTime.now(), descripcion: 'Agendada desde ${origen.etiqueta}', usuario: _usuario)],
    );
    state = [...state, nueva];

    if (citaOrigenId == null) _avisarNuevaCita(nueva);
    if (enviarConfirmacion && _enviarConfirmacion(nueva)) _simularRespuesta(nueva.id);
    return nueva;
  }

  void cambiarEstado(String citaId, EstadoCita nuevo, {String? motivo, String canal = 'recepcion'}) {
    final c = porId(citaId);
    if (c == null) throw const ErrorAgenda('Cita no encontrada');
    if (!c.estado.siguientesPermitidos.contains(nuevo)) {
      throw ErrorAgenda('No se puede pasar de "${c.estado.etiqueta}" a "${nuevo.etiqueta}"');
    }
    final ahora = DateTime.now();
    final descripcion = switch (nuevo) {
      EstadoCita.confirmada => 'Confirmada por $canal',
      EstadoCita.enSala => 'Llegó el paciente',
      EstadoCita.enConsulta => 'Inició la consulta',
      EstadoCita.atendida => 'Consulta terminada',
      EstadoCita.cancelada => 'Cancelada${motivo != null && motivo.isNotEmpty ? ': $motivo' : ''}',
      EstadoCita.noAsistio => 'Marcada como no asistió',
      EstadoCita.reagendada => 'Reagendada',
      EstadoCita.agendada => 'Agendada',
    };
    final actualizada = c.copyWith(
      estado: nuevo,
      confirmadaEn: nuevo == EstadoCita.confirmada ? ahora : null,
      confirmacionCanal: nuevo == EstadoCita.confirmada ? canal : null,
      motivoCancelacion: nuevo == EstadoCita.cancelada ? motivo : null,
      historial: [...c.historial, EventoCita(fecha: ahora, descripcion: descripcion, usuario: _usuario)],
    );
    _reemplazar(actualizada);

    if (nuevo == EstadoCita.cancelada) {
      _avisarPaciente(actualizada, 'cancelada');
      final p = ref.read(pacientesProvider.notifier).porId(c.pacienteId);
      ref.read(notificacionesProvider.notifier).agregar(
            TipoNotificacion.citaCancelada,
            'Cita cancelada',
            '${p?.nombreCorto ?? 'Paciente'} · ${fechaRelativa(c.inicio)} ${hora(c.inicio)}${motivo != null ? ' · $motivo' : ''}',
            ruta: '/agenda',
          );
    }
  }

  /// Crea la nueva cita y marca la original como reagendada.
  Cita reagendar(String citaId, {required DateTime inicio, String? doctorId, String? sillonId}) {
    final c = porId(citaId);
    if (c == null) throw const ErrorAgenda('Cita no encontrada');
    if (!c.estado.siguientesPermitidos.contains(EstadoCita.reagendada)) {
      throw ErrorAgenda('Una cita ${c.estado.etiqueta.toLowerCase()} no se puede reagendar');
    }
    final nueva = crear(
      pacienteId: c.pacienteId,
      doctorId: doctorId ?? c.doctorId,
      sillonId: sillonId ?? c.sillonId,
      tratamientoId: c.tratamientoId,
      motivo: c.motivo,
      inicio: inicio,
      duracionMin: c.duracion.inMinutes,
      origen: OrigenCita.app,
      enviarConfirmacion: false,
      citaOrigenId: c.id,
    );
    cambiarEstado(c.id, EstadoCita.reagendada);
    _avisarPaciente(nueva, 'reagendada');
    return nueva;
  }

  void reenviarRecordatorio(String citaId) {
    final c = porId(citaId);
    if (c == null) return;
    final p = ref.read(pacientesProvider.notifier).porId(c.pacienteId);
    if (p == null || !p.puedeRecibirWhatsapp) {
      throw const ErrorAgenda('El paciente no tiene WhatsApp con consentimiento registrado');
    }
    final cat = ref.read(catalogoProvider);
    ref.read(conversacionesProvider.notifier).registrarEnvio(
          telefono: p.telefonoNotificaciones!,
          nombre: p.nombreCorto,
          pacienteId: p.id,
          texto: 'Hola ${p.nombre}, te recordamos tu cita en ${ref.read(datosDemoProvider).nombreConsultorio}: '
              '${fechaRelativa(c.inicio).toLowerCase()}, ${hora12(c.inicio)} con ${cat.doctor(c.doctorId)?.nombre ?? ''}. '
              '¿Nos confirmas tu asistencia?',
          botones: const ['Confirmar', 'Reagendar', 'Cancelar'],
        );
    _reemplazar(c.copyWith(
      recordatoriosEnviados: c.recordatoriosEnviados + 1,
      historial: [...c.historial, EventoCita(fecha: DateTime.now(), descripcion: 'Recordatorio reenviado por WhatsApp', usuario: _usuario)],
    ));
    _simularRespuesta(c.id);
  }

  /// Aviso para el doctor (y el personal) de que se agendó una cita.
  void _avisarNuevaCita(Cita c) {
    final cat = ref.read(catalogoProvider);
    final p = ref.read(pacientesProvider.notifier).porId(c.pacienteId);
    final motivo = cat.tratamiento(c.tratamientoId)?.nombre ?? c.motivo ?? 'Consulta';
    ref.read(notificacionesProvider.notifier).agregar(
          TipoNotificacion.citaNueva,
          'Nueva cita · ${cat.doctor(c.doctorId)?.nombreCorto ?? ''}',
          '${p?.nombreCorto ?? 'Paciente'} · $motivo · ${fechaRelativa(c.inicio)} ${hora(c.inicio)}',
          ruta: '/agenda',
        );
  }

  /// Demostración: el paciente "contesta" Confirmar por WhatsApp unos segundos después.
  /// Con la API real esto llega por el webhook de Meta y el WebSocket de la agenda.
  void _simularRespuesta(String citaId) {
    if (!ref.read(simulacionDemoProvider)) return;
    _temporizadores.add(Timer(const Duration(seconds: segundosRespuestaSimulada), () {
      final c = porId(citaId);
      if (c == null || c.estado != EstadoCita.agendada) return;
      final p = ref.read(pacientesProvider.notifier).porId(c.pacienteId);
      if (p == null || !p.puedeRecibirWhatsapp) return;
      final conv = ref.read(conversacionesProvider.notifier);
      conv.registrarEntrante(telefono: p.telefonoNotificaciones!, nombre: p.nombreCorto, pacienteId: p.id, texto: 'Confirmar');
      conv.registrarEnvio(
        telefono: p.telefonoNotificaciones!,
        nombre: p.nombreCorto,
        pacienteId: p.id,
        texto: '¡Gracias, ${p.nombre}! Tu cita quedó confirmada ✅ Te sugerimos llegar 10 minutos antes.',
        esPlantilla: false,
      );
      try {
        cambiarEstado(citaId, EstadoCita.confirmada, canal: 'whatsapp');
      } on ErrorAgenda {
        return;
      }
      ref.read(notificacionesProvider.notifier).agregar(
            TipoNotificacion.citaConfirmada,
            'Confirmó por WhatsApp ✅',
            '${p.nombreCorto} · ${fechaRelativa(c.inicio)} ${hora(c.inicio)}',
            ruta: '/agenda',
          );
    }));
  }

  /// Envía la confirmación por WhatsApp. Devuelve false si el paciente no tiene consentimiento.
  bool _enviarConfirmacion(Cita c) {
    final p = ref.read(pacientesProvider.notifier).porId(c.pacienteId);
    if (p == null || !p.puedeRecibirWhatsapp) return false;
    final cat = ref.read(catalogoProvider);
    final datos = ref.read(datosDemoProvider);
    ref.read(conversacionesProvider.notifier).registrarEnvio(
          telefono: p.telefonoNotificaciones!,
          nombre: p.nombreCorto,
          pacienteId: p.id,
          texto: 'Hola ${p.nombre}, tu cita en ${datos.nombreConsultorio} quedó agendada para el '
              '${fechaLarga(c.inicio).toLowerCase()} a las ${hora12(c.inicio)} con ${cat.doctor(c.doctorId)?.nombre ?? ''}. '
              'Te enviaremos un recordatorio.',
        );
    return true;
  }

  void _avisarPaciente(Cita c, String accion) {
    final Paciente? p = ref.read(pacientesProvider.notifier).porId(c.pacienteId);
    if (p == null || !p.puedeRecibirWhatsapp) return;
    final cat = ref.read(catalogoProvider);
    ref.read(conversacionesProvider.notifier).registrarEnvio(
          telefono: p.telefonoNotificaciones!,
          nombre: p.nombreCorto,
          pacienteId: p.id,
          texto: 'Hola ${p.nombre}, tu cita fue $accion: ${fechaLarga(c.inicio).toLowerCase()} a las ${hora12(c.inicio)} '
              'con ${cat.doctor(c.doctorId)?.nombre ?? ''}.',
        );
  }

  void _reemplazar(Cita nueva) {
    state = [for (final c in state) c.id == nueva.id ? nueva : c];
  }
}

final citasProvider = NotifierProvider<CitasNotifier, List<Cita>>(CitasNotifier.new);

/// Citas de un día, ordenadas por hora.
final citasDelDiaProvider = Provider.family<List<Cita>, DateTime>((ref, dia) {
  final lista = ref.watch(citasProvider).where((c) => mismoDia(c.inicio, dia)).toList()
    ..sort((a, b) => a.inicio.compareTo(b.inicio));
  return lista;
});

/// Citas de un paciente, de la más reciente a la más antigua.
final citasPacienteProvider = Provider.family<List<Cita>, String>((ref, pacienteId) {
  final lista = ref.watch(citasProvider).where((c) => c.pacienteId == pacienteId).toList()
    ..sort((a, b) => b.inicio.compareTo(a.inicio));
  return lista;
});

/// Próxima cita vigente de un paciente.
final proximaCitaProvider = Provider.family<Cita?, String>((ref, pacienteId) {
  final ahora = DateTime.now();
  final futuras = ref
      .watch(citasProvider)
      .where((c) => c.pacienteId == pacienteId && c.estado.ocupaHorario && !c.estado.esFinal && c.fin.isAfter(ahora))
      .toList()
    ..sort((a, b) => a.inicio.compareTo(b.inicio));
  return futuras.isEmpty ? null : futuras.first;
});

/// Horarios disponibles: misma lógica que dental.horarios_disponibles() en la base.
List<DateTime> horariosDisponibles({
  required Doctor doctor,
  required DateTime fecha,
  required int duracionMin,
  required List<Cita> citas,
  String? sillonId,
  int pasoMin = 30,
  String? ignorarCitaId,
  DateTime? ahora,
}) {
  final momento = ahora ?? DateTime.now();
  final rangos = doctor.horario[fecha.weekday] ?? const <RangoHorario>[];
  final resultado = <DateTime>[];
  for (final r in rangos) {
    for (var m = r.inicio; m + duracionMin <= r.fin; m += pasoMin) {
      final ini = DateTime(fecha.year, fecha.month, fecha.day, m ~/ 60, m % 60);
      final fin = ini.add(Duration(minutes: duracionMin));
      if (!ini.isAfter(momento)) continue;
      final ocupado = citas.any((c) =>
          c.id != ignorarCitaId &&
          c.estado.ocupaHorario &&
          c.traslapa(ini, fin) &&
          (c.doctorId == doctor.id || (sillonId != null && c.sillonId == sillonId)));
      if (!ocupado) resultado.add(ini);
    }
  }
  return resultado;
}
