import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/acciones.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/catalogo.dart';
import '../../data/models/cita.dart';
import '../../state/base_providers.dart';
import '../../state/citas_provider.dart';
import '../../state/pacientes_provider.dart';

Future<void> mostrarDetalleCita(BuildContext context, String citaId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, controller) => CitaDetalle(citaId: citaId, controller: controller),
    ),
  );
}

class CitaDetalle extends ConsumerWidget {
  const CitaDetalle({super.key, required this.citaId, this.controller});
  final String citaId;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cita = ref.watch(citasProvider.select((l) => l.where((c) => c.id == citaId).firstOrNull));
    if (cita == null) return const Vacio(icono: Icons.event_busy, mensaje: 'La cita ya no existe');
    final sesion = ref.watch(sesionProvider);
    final puedeGestionar = sesion?.puede(Permiso.agendaGestionar) ?? false;
    final puedeExpediente = sesion?.puede(Permiso.expedienteVer) ?? false;
    final cat = ref.watch(catalogoProvider);
    final p = ref.watch(pacienteProvider(cita.pacienteId));
    final d = cat.doctor(cita.doctorId);
    final t = cat.tratamiento(cita.tratamientoId);
    final s = cat.sillon(cita.sillonId);
    final notifier = ref.read(citasProvider.notifier);
    final siguientes = cita.estado.siguientesPermitidos;
    final router = GoRouter.of(context);

    void cambiar(EstadoCita e, {String? motivo, String canal = 'recepcion'}) {
      try {
        notifier.cambiarEstado(cita.id, e, motivo: motivo, canal: canal);
        mostrarMensaje(context, 'Cita: ${e.etiqueta.toLowerCase()}');
      } on ErrorAgenda catch (err) {
        mostrarMensaje(context, err.mensaje, error: true);
      }
    }

    Future<void> cancelar() async {
      final motivo = await _pedirMotivo(context);
      if (motivo == null) return;
      cambiar(EstadoCita.cancelada, motivo: motivo);
    }

    final acciones = <Widget>[
      if (puedeGestionar && siguientes.contains(EstadoCita.confirmada))
        _Accion(Icons.check_circle_outline, 'Confirmar (llamada)', () => cambiar(EstadoCita.confirmada, canal: 'telefono')),
      if (puedeGestionar && siguientes.contains(EstadoCita.enSala))
        _Accion(Icons.how_to_reg_outlined, 'Marcar llegada', () => cambiar(EstadoCita.enSala), principal: true),
      if (siguientes.contains(EstadoCita.enConsulta) && puedeExpediente)
        _Accion(Icons.medical_services_outlined, 'Iniciar consulta', () {
          cambiar(EstadoCita.enConsulta);
          Navigator.pop(context);
          router.go('/pacientes/${cita.pacienteId}');
        }, principal: true),
      if (siguientes.contains(EstadoCita.atendida) && puedeExpediente)
        _Accion(Icons.task_alt, 'Terminar y registrar nota', () {
          cambiar(EstadoCita.atendida);
          Navigator.pop(context);
          router.push('/paciente/${cita.pacienteId}/nota?cita=${cita.id}');
        }, principal: true),
      if (puedeGestionar && cita.estado == EstadoCita.agendada && p != null && p.puedeRecibirWhatsapp)
        _Accion(Icons.send_outlined, 'Reenviar recordatorio', () {
          try {
            notifier.reenviarRecordatorio(cita.id);
            mostrarMensaje(context, 'Recordatorio enviado por WhatsApp');
          } on ErrorAgenda catch (e) {
            mostrarMensaje(context, e.mensaje, error: true);
          }
        }),
      if (puedeGestionar && siguientes.contains(EstadoCita.reagendada))
        _Accion(Icons.event_repeat, 'Reagendar', () {
          Navigator.pop(context);
          router.push('/cita/nueva?reagendar=${cita.id}');
        }),
      if (puedeGestionar && siguientes.contains(EstadoCita.noAsistio) && cita.inicio.isBefore(DateTime.now()))
        _Accion(Icons.person_off_outlined, 'No asistió', () => cambiar(EstadoCita.noAsistio)),
      if (puedeGestionar && siguientes.contains(EstadoCita.cancelada))
        _Accion(Icons.cancel_outlined, 'Cancelar cita', cancelar, peligro: true),
    ];

    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        Row(
          children: [
            Avatar(p?.iniciales ?? '?', tamano: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p?.nombreCompleto ?? 'Paciente', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                  Text('Exp. ${p?.expediente ?? '—'}${p?.edad != null ? ' · ${p!.edad} años' : ''}',
                      style: const TextStyle(color: AppColores.tenue, fontSize: 13)),
                ],
              ),
            ),
            EtiquetaEstadoCita(cita),
          ],
        ),
        const SizedBox(height: 14),
        if (p != null && p.alertas.isNotEmpty) ...[
          BannerAlerta('Alerta médica: ${p.alertas.map((a) => a.texto).join(' · ')}'),
          const SizedBox(height: 12),
        ],
        Tarjeta(
          child: Column(
            children: [
              FilaDato('Fecha', fechaLarga(cita.inicio)),
              FilaDato('Hora', '${hora(cita.inicio)} – ${hora(cita.fin)} (${cita.duracion.inMinutes} min)'),
              FilaDato('Motivo', t?.nombre ?? cita.motivo ?? 'Consulta'),
              FilaDato('Doctor', d?.nombre ?? '—'),
              FilaDato('Sillón', s?.nombre ?? 'Sin asignar'),
              FilaDato('Agendada desde', cita.origen.etiqueta),
              if (cita.confirmadaEn != null)
                FilaDato('Confirmó', '${fechaRelativa(cita.confirmadaEn!)} ${hora(cita.confirmadaEn!)} · ${cita.confirmacionCanal ?? ''}'),
              if (p != null) FilaDato('WhatsApp', p.puedeRecibirWhatsapp ? telefono(p.telefonoNotificaciones) : 'Sin consentimiento'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (p != null)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    router.go('/pacientes/${p.id}');
                  },
                  icon: const Icon(Icons.person_outline, size: 18),
                  label: const Text('Ficha'),
                ),
              ),
              if (p.telefonoNotificaciones != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => llamar(context, p.telefonoNotificaciones!),
                    icon: const Icon(Icons.call_outlined, size: 18),
                    label: const Text('Llamar'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => abrirWhatsapp(context, p.telefonoNotificaciones!),
                    icon: const Icon(Icons.chat_outlined, size: 18),
                    label: const Text('Chat'),
                  ),
                ),
              ],
            ],
          ),
        if (acciones.isNotEmpty) ...[
          const TituloSeccion('Acciones'),
          ...acciones,
        ],
        const TituloSeccion('Historial'),
        for (final e in cita.historial.reversed)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.circle, size: 10, color: AppColores.primario),
            minLeadingWidth: 10,
            title: Text(e.descripcion),
            subtitle: Text('${fechaRelativa(e.fecha)} ${hora(e.fecha)}${e.usuario != null ? ' · ${e.usuario}' : ''}'),
          ),
      ],
    );
  }
}

class _Accion extends StatelessWidget {
  const _Accion(this.icono, this.texto, this.onTap, {this.principal = false, this.peligro = false});
  final IconData icono;
  final String texto;
  final VoidCallback onTap;
  final bool principal;
  final bool peligro;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: principal
          ? FilledButton.icon(onPressed: onTap, icon: Icon(icono), label: Text(texto))
          : OutlinedButton.icon(
              onPressed: onTap,
              icon: Icon(icono),
              label: Text(texto),
              style: peligro
                  ? OutlinedButton.styleFrom(foregroundColor: AppColores.peligro, side: const BorderSide(color: AppColores.peligro))
                  : null,
            ),
    );
  }
}

Future<String?> _pedirMotivo(BuildContext context) {
  final ctrl = TextEditingController();
  const opciones = ['El paciente no puede asistir', 'Reprogramará después', 'Doctor no disponible', 'Paciente enfermo'];
  return showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Cancelar cita'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final o in opciones)
                  ActionChip(label: Text(o, style: const TextStyle(fontSize: 12)), onPressed: () => setState(() => ctrl.text = o)),
              ],
            ),
            const SizedBox(height: 12),
            TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Motivo'), maxLines: 2),
            const SizedBox(height: 8),
            const Text('Se avisará al paciente por WhatsApp y el horario quedará libre.',
                style: TextStyle(fontSize: 12, color: AppColores.tenue)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Volver')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColores.peligro),
            onPressed: () => Navigator.pop(context, ctrl.text.trim().isEmpty ? 'Sin motivo' : ctrl.text.trim()),
            child: const Text('Cancelar cita'),
          ),
        ],
      ),
    ),
  );
}
