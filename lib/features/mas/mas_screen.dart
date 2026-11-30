import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/catalogo.dart';
import '../../data/models/cita.dart';
import '../../state/base_providers.dart';
import '../../state/citas_provider.dart';
import '../../state/cobros_provider.dart';
import '../../data/models/mensajes.dart';
import '../../state/avisos_provider.dart';
import '../../state/mensajes_provider.dart';

class MasScreen extends ConsumerWidget {
  const MasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesion = ref.watch(sesionProvider);
    if (sesion == null) return const SizedBox.shrink();
    final u = sesion.usuario;
    final doctor = ref.watch(catalogoProvider).doctor(u.doctorId);
    final pendientes = ref.watch(notificacionesPendientesProvider);
    final noLeidos = ref.watch(mensajesNoLeidosProvider);
    final hoy = ref.watch(citasDelDiaProvider(soloFecha(DateTime.now())));
    final vigentes = hoy.where((c) => c.estado.ocupaHorario).toList();
    final confirmadas = vigentes.where((c) => c.estado != EstadoCita.agendada).length;
    final ingresos = ref.watch(ingresosHoyProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Más')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Tarjeta(
            child: Row(children: [
              Avatar(u.nombre.replaceAll(RegExp(r'^(Dra?\.|Dr\.)\s*'), '').split(' ').take(2).map((e) => e[0]).join(), tamano: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u.nombre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  Text('${u.rol.etiqueta}${doctor != null ? ' · ${doctor.especialidad}' : ''}',
                      style: const TextStyle(color: AppColores.tenue, fontSize: 13)),
                  Text('${sesion.consultorio} · ${sesion.sucursal}', style: const TextStyle(color: AppColores.tenue, fontSize: 12)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _Kpi('Citas hoy', '${vigentes.length}')),
            const SizedBox(width: 8),
            Expanded(child: _Kpi('Confirmadas', vigentes.isEmpty ? '—' : '${(confirmadas * 100 / vigentes.length).round()}%')),
            if (sesion.puede(Permiso.cobroRegistrar)) ...[
              const SizedBox(width: 8),
              Expanded(child: _Kpi('Cobrado hoy', moneda(ingresos))),
            ],
          ]),
          const TituloSeccion('Comunicación'),
          Tarjeta(
            padding: EdgeInsets.zero,
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.notifications_none),
                title: const Text('Notificaciones'),
                trailing: _Contador(pendientes),
                onTap: () => context.go('/mas/notificaciones'),
              ),
              if (sesion.puede(Permiso.whatsappConversaciones)) ...[
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.chat_outlined, color: AppColores.whatsapp),
                  title: const Text('Mensajes de WhatsApp'),
                  subtitle: const Text('Conversaciones con pacientes y bot de citas'),
                  trailing: _Contador(noLeidos),
                  onTap: () => context.go('/mas/mensajes'),
                ),
              ],
            ]),
          ),
          const TituloSeccion('Notificaciones en el teléfono'),
          Tarjeta(
            padding: EdgeInsets.zero,
            child: Column(children: [
              SwitchListTile(
                value: ref.watch(simulacionDemoProvider),
                onChanged: (v) => ref.read(simulacionDemoProvider.notifier).cambiar(v),
                title: const Text('Simular respuestas de pacientes'),
                subtitle: const Text(
                  'Modo demostración: $segundosRespuestaSimulada s después de agendar o reenviar un recordatorio, '
                  'el paciente "confirma" por WhatsApp y llega la notificación.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined, color: AppColores.primario),
                title: const Text('Enviar notificación de prueba'),
                subtitle: const Text('Aparece en la barra del teléfono; al tocarla abre la agenda', style: TextStyle(fontSize: 12)),
                onTap: () {
                  ref.read(notificacionesProvider.notifier).agregar(
                        TipoNotificacion.sistema,
                        'Prueba de notificación 🦷',
                        'Si ves esto en la barra del teléfono, las notificaciones están funcionando.',
                        ruta: '/agenda',
                      );
                  mostrarMensaje(context, 'Notificación enviada');
                },
              ),
            ]),
          ),
          if (doctor != null) ...[
            const TituloSeccion('Mis avisos'),
            Tarjeta(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Cómo quieres recibir tu agenda diaria y los cambios de citas',
                    style: TextStyle(fontSize: 13, color: AppColores.tenue)),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final canal in CanalAvisos.values)
                    ChoiceChip(
                      label: Text(canal.etiqueta),
                      selected: doctor.canalAvisos == canal,
                      showCheckmark: false,
                      labelStyle: TextStyle(color: doctor.canalAvisos == canal ? Colors.white : AppColores.texto, fontSize: 12.5),
                      onSelected: (_) => ref.read(doctoresProvider.notifier).cambiarCanalAvisos(doctor.id, canal),
                    ),
                ]),
              ]),
            ),
          ],
          const TituloSeccion('Cuenta'),
          Tarjeta(
            padding: EdgeInsets.zero,
            child: Column(children: [
              const ListTile(leading: Icon(Icons.store_mall_directory_outlined), title: Text('Sucursal'), subtitle: Text('Centro')),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.verified_user_outlined),
                title: const Text('Permisos de mi rol'),
                subtitle: Text(u.rol.etiqueta),
                onTap: () => _verPermisos(context, u.rol),
              ),
              const Divider(),
              const ListTile(leading: Icon(Icons.info_outline), title: Text('Acerca de'), subtitle: Text('Gestión Dental 0.1.0 · datos de demostración')),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: AppColores.peligro),
                title: const Text('Cerrar sesión', style: TextStyle(color: AppColores.peligro)),
                onTap: () async {
                  final ok = await confirmar(context, titulo: 'Cerrar sesión', mensaje: '¿Quieres salir de tu cuenta?', aceptar: 'Salir');
                  if (ok) ref.read(sesionProvider.notifier).cerrar();
                },
              ),
            ]),
          ),
        ],
      ),
    );
  }

  void _verPermisos(BuildContext context, Rol rol) {
    const nombres = {
      Permiso.agendaGestionar: 'Agendar, mover y cancelar citas',
      Permiso.agendaVerTodos: 'Ver la agenda de todos los doctores',
      Permiso.pacienteGestionar: 'Registrar y editar pacientes',
      Permiso.expedienteVer: 'Ver expediente clínico',
      Permiso.expedienteEditar: 'Registrar notas, odontograma y archivos',
      Permiso.planGestionar: 'Planes de tratamiento y presupuestos',
      Permiso.cobroRegistrar: 'Registrar pagos',
      Permiso.inventarioGestionar: 'Entradas, ajustes y mermas de inventario',
      Permiso.inventarioConsumo: 'Registrar consumo de materiales',
      Permiso.whatsappConversaciones: 'Atender conversaciones de WhatsApp',
      Permiso.configuracion: 'Configurar el consultorio',
    };
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text('Rol: ${rol.etiqueta}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final p in Permiso.values)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(rol.permisos.contains(p) ? Icons.check_circle : Icons.remove_circle_outline,
                  color: rol.permisos.contains(p) ? AppColores.exito : AppColores.borde),
              title: Text(nombres[p] ?? p.name),
            ),
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.titulo, this.valor);
  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) => Tarjeta(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo, style: const TextStyle(fontSize: 11.5, color: AppColores.tenue)),
          FittedBox(child: Text(valor, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
        ]),
      );
}

class _Contador extends StatelessWidget {
  const _Contador(this.n);
  final int n;

  @override
  Widget build(BuildContext context) => n == 0
      ? const Icon(Icons.chevron_right, color: AppColores.tenue)
      : Row(mainAxisSize: MainAxisSize.min, children: [
          Badge.count(count: n, backgroundColor: AppColores.acento),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right, color: AppColores.tenue),
        ]);
}
