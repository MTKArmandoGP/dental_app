import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formato.dart';
import '../../../core/utils/ids.dart';
import '../../../core/widgets/comunes.dart';
import '../../../data/models/catalogo.dart';
import '../../../data/models/expediente.dart';
import '../../../state/base_providers.dart';
import '../../../state/expediente_provider.dart';
import '../../../state/mensajes_provider.dart';
import '../../../state/pacientes_provider.dart';
import '../../../state/tratamientos_service.dart';

class TabPlan extends ConsumerWidget {
  const TabPlan({super.key, required this.pacienteId});
  final String pacienteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planes = ref.watch(planesPacienteProvider(pacienteId));
    final sesion = ref.watch(sesionProvider);
    final puedeGestionar = sesion?.puede(Permiso.planGestionar) ?? false;
    final cat = ref.watch(catalogoProvider);

    if (planes.isEmpty) {
      return Vacio(
        icono: Icons.assignment_outlined,
        mensaje: 'El paciente no tiene plan de tratamiento',
        accion: puedeGestionar
            ? FilledButton.icon(
                onPressed: () => ref
                    .read(planesProvider.notifier)
                    .crear(pacienteId, sesion?.usuario.doctorId ?? cat.doctores.first.id),
                icon: const Icon(Icons.add),
                label: const Text('Crear plan'),
              )
            : null,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        for (final plan in planes) _VistaPlan(plan: plan, puedeGestionar: puedeGestionar),
      ],
    );
  }
}

class _VistaPlan extends ConsumerWidget {
  const _VistaPlan({required this.plan, required this.puedeGestionar});
  final PlanTratamiento plan;
  final bool puedeGestionar;

  Future<void> _registrarSesion(BuildContext context, WidgetRef ref, PlanPartida partida, String nombre) async {
    final monto = montoSesion(total: partida.total, sesion: partida.sesionesRealizadas + 1, totalSesiones: partida.sesionesTotales);
    final ok = await confirmar(
      context,
      titulo: 'Registrar sesión',
      mensaje: '$nombre${partida.sesionesTotales > 1 ? ' · sesión ${partida.sesionesRealizadas + 1} de ${partida.sesionesTotales}' : ''}\n\n'
          'Se generará un cargo de ${moneda(monto)}, se descontarán los materiales del inventario '
          'y se enviarán las indicaciones postoperatorias por WhatsApp si aplican.',
      aceptar: 'Registrar',
    );
    if (!ok || !context.mounted) return;
    try {
      final r = ref.read(tratamientosServiceProvider).registrarSesion(planId: plan.id, partidaId: partida.id);
      if (context.mounted) {
        mostrarMensaje(context, 'Sesión registrada · cargo de ${moneda(r.monto)}${r.terminada ? ' · tratamiento terminado' : ''}');
      }
    } on ErrorExpediente catch (e) {
      if (context.mounted) mostrarMensaje(context, e.mensaje, error: true);
    }
  }

  Future<void> _agregar(BuildContext context, WidgetRef ref) async {
    final cat = ref.read(catalogoProvider);
    final t = await mostrarSelector<Tratamiento>(
      context,
      titulo: 'Agregar tratamiento',
      opciones: cat.tratamientos,
      etiqueta: (t) => t.nombre,
      subtitulo: (t) => '${t.categoria} · ${moneda(t.precio)}',
    );
    if (t == null || !context.mounted) return;
    int? pieza;
    if (t.porPieza) {
      pieza = await _pedirPieza(context);
      if (pieza == null) return;
    }
    ref.read(planesProvider.notifier).agregarPartida(
          plan.id,
          PlanPartida(
            id: nuevoId('pp'),
            tratamientoId: t.id,
            doctorId: ref.read(sesionProvider)?.usuario.doctorId,
            pieza: pieza,
            fase: plan.partidas.fold<int>(1, (m, p) => p.fase > m ? p.fase : m),
            precio: t.precio,
            sesionesTotales: t.sesiones,
          ),
        );
  }

  void _enviarPresupuesto(BuildContext context, WidgetRef ref) {
    final p = ref.read(pacientesProvider.notifier).porId(plan.pacienteId);
    if (p == null || !p.puedeRecibirWhatsapp) {
      mostrarMensaje(context, 'El paciente no tiene WhatsApp con consentimiento', error: true);
      return;
    }
    final texto = ref.read(tratamientosServiceProvider).textoPresupuesto(plan);
    ref.read(conversacionesProvider.notifier).registrarEnvio(
          telefono: p.telefonoNotificaciones!,
          nombre: p.nombreCorto,
          pacienteId: p.id,
          texto: 'Hola ${p.nombre}, te compartimos tu presupuesto:\n$texto',
          botones: const ['Acepto', 'Tengo dudas'],
        );
    mostrarMensaje(context, 'Presupuesto enviado por WhatsApp');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cat = ref.watch(catalogoProvider);
    final fases = plan.partidas.map((p) => p.fase).toSet().toList()..sort();
    final abierto = plan.estado != EstadoPlan.terminado && plan.estado != EstadoPlan.rechazado;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Tarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text('Presupuesto #P-${plan.folio.toString().padLeft(4, '0')}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  ),
                  Etiqueta(
                    plan.estado.etiqueta,
                    color: plan.estado == EstadoPlan.terminado ? AppColores.exito : AppColores.primario,
                    fondo: plan.estado == EstadoPlan.terminado ? AppColores.exitoClaro : AppColores.primarioClaro,
                  ),
                ]),
                Text(
                  '${cat.doctor(plan.doctorId)?.nombre ?? ''} · ${fechaCorta(plan.creadoEn)}'
                  '${plan.vigenciaHasta != null ? ' · vigente al ${fechaCorta(plan.vigenciaHasta!)}' : ''}',
                  style: const TextStyle(fontSize: 12.5, color: AppColores.tenue),
                ),
                const SizedBox(height: 10),
                BarraNivel(valor: plan.avance),
                const SizedBox(height: 6),
                Row(children: [
                  Text('${plan.realizadas} de ${plan.vigentes} realizados', style: const TextStyle(fontSize: 12.5, color: AppColores.tenue)),
                  const Spacer(),
                  Text('Total ${moneda(plan.total)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
                if (puedeGestionar && abierto) ...[
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (plan.estado == EstadoPlan.propuesto)
                      ActionChip(
                        avatar: const Icon(Icons.verified_outlined, size: 18),
                        label: const Text('Marcar aceptado'),
                        onPressed: () => ref.read(planesProvider.notifier).cambiarEstado(plan.id, EstadoPlan.aceptado),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.chat_outlined, size: 18, color: AppColores.whatsapp),
                      label: const Text('Enviar por WhatsApp'),
                      onPressed: () => _enviarPresupuesto(context, ref),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 18),
                      label: const Text('Agregar tratamiento'),
                      onPressed: () => _agregar(context, ref),
                    ),
                  ]),
                ],
              ],
            ),
          ),
          for (final f in fases) ...[
            TituloSeccion('Fase $f'),
            for (final pp in plan.partidas.where((x) => x.fase == f))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _FilaPartida(
                  partida: pp,
                  nombre: cat.tratamiento(pp.tratamientoId)?.nombre ?? 'Tratamiento',
                  doctor: cat.doctor(pp.doctorId)?.nombreCorto,
                  puedeGestionar: puedeGestionar && abierto,
                  onSesion: () => _registrarSesion(context, ref, pp, cat.tratamiento(pp.tratamientoId)?.nombre ?? ''),
                  onCancelar: () => ref.read(planesProvider.notifier).cancelarPartida(plan.id, pp.id),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _FilaPartida extends StatelessWidget {
  const _FilaPartida({
    required this.partida,
    required this.nombre,
    this.doctor,
    required this.puedeGestionar,
    required this.onSesion,
    required this.onCancelar,
  });

  final PlanPartida partida;
  final String nombre;
  final String? doctor;
  final bool puedeGestionar;
  final VoidCallback onSesion;
  final VoidCallback onCancelar;

  @override
  Widget build(BuildContext context) {
    final pp = partida;
    final (color, fondo) = switch (pp.estado) {
      EstadoPartida.realizado => (AppColores.exito, AppColores.exitoClaro),
      EstadoPartida.enProceso => (AppColores.aviso, AppColores.avisoClaro),
      EstadoPartida.cancelado => (AppColores.tenue, AppColores.gris),
      EstadoPartida.pendiente => (AppColores.azul, AppColores.azulClaro),
    };
    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            if (pp.pieza != null)
              Container(
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: AppColores.primarioClaro, borderRadius: BorderRadius.circular(8)),
                child: Text('${pp.pieza}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColores.primario)),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$nombre${pp.superficies.isNotEmpty ? ' (${pp.superficies.map((s) => s.clave).join('')})' : ''}',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: pp.estado == EstadoPartida.cancelado ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  Text(
                    [
                      ?doctor,
                      if (pp.sesionesTotales > 1) 'Sesión ${pp.sesionesRealizadas} de ${pp.sesionesTotales}',
                    ].join(' · '),
                    style: const TextStyle(fontSize: 12.5, color: AppColores.tenue),
                  ),
                ],
              ),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(moneda(pp.total), style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Etiqueta(pp.estado.etiqueta, color: color, fondo: fondo),
            ]),
          ]),
          if (pp.sesionesTotales > 1 && pp.estado != EstadoPartida.cancelado) ...[
            const SizedBox(height: 8),
            BarraNivel(valor: pp.sesionesRealizadas / pp.sesionesTotales, color: color, alto: 6),
          ],
          if (puedeGestionar && pp.abierta) ...[
            const SizedBox(height: 8),
            Row(children: [
              if (pp.sesionesRealizadas == 0)
                TextButton(
                  onPressed: onCancelar,
                  style: TextButton.styleFrom(foregroundColor: AppColores.tenue),
                  child: const Text('Quitar'),
                ),
              const Spacer(),
              FilledButton.tonalIcon(
                onPressed: onSesion,
                icon: const Icon(Icons.check, size: 18),
                label: Text(pp.sesionesTotales > 1 ? 'Registrar sesión ${pp.sesionesRealizadas + 1}' : 'Marcar realizado'),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}

Future<int?> _pedirPieza(BuildContext context) {
  final ctrl = TextEditingController();
  return showDialog<int>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Pieza dental'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
        decoration: const InputDecoration(labelText: 'Número FDI (ej. 36)', helperText: 'Permanentes 11–48 · temporales 51–85'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () {
            final n = int.tryParse(ctrl.text);
            if (n == null || !Fdi.esValida(n)) return;
            Navigator.pop(context, n);
          },
          child: const Text('Aceptar'),
        ),
      ],
    ),
  );
}
