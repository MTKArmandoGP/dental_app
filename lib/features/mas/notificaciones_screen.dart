import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/mensajes.dart';
import '../../state/mensajes_provider.dart';

class NotificacionesScreen extends ConsumerWidget {
  const NotificacionesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = ref.watch(notificacionesProvider);
    final hayPendientes = lista.any((n) => !n.leida);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificaciones'),
        actions: [
          if (hayPendientes)
            TextButton(onPressed: () => ref.read(notificacionesProvider.notifier).marcarTodas(), child: const Text('Marcar leídas')),
        ],
      ),
      body: lista.isEmpty
          ? const Vacio(icono: Icons.notifications_off_outlined, mensaje: 'Sin notificaciones')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: lista.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final n = lista[i];
                final (icono, color) = switch (n.tipo) {
                  TipoNotificacion.citaNueva => (Icons.event_available, AppColores.azul),
                  TipoNotificacion.citaConfirmada => (Icons.check_circle_outline, AppColores.exito),
                  TipoNotificacion.citaCancelada => (Icons.event_busy, AppColores.peligro),
                  TipoNotificacion.inventario => (Icons.inventory_2_outlined, AppColores.aviso),
                  TipoNotificacion.mensaje => (Icons.chat_outlined, AppColores.whatsapp),
                  TipoNotificacion.sistema => (Icons.info_outline, AppColores.tenue),
                };
                return Tarjeta(
                  color: n.leida ? Colors.white : AppColores.primarioClaro.withValues(alpha: 0.5),
                  onTap: () {
                    ref.read(notificacionesProvider.notifier).marcarLeida(n.id);
                    if (n.ruta != null) context.go(n.ruta!);
                  },
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    CircleAvatar(backgroundColor: color.withValues(alpha: 0.12), child: Icon(icono, color: color, size: 20)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(n.titulo, style: TextStyle(fontWeight: n.leida ? FontWeight.w500 : FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(n.cuerpo, style: const TextStyle(fontSize: 13, color: AppColores.tenue)),
                        const SizedBox(height: 4),
                        Text(haceCuanto(n.fecha), style: const TextStyle(fontSize: 11.5, color: AppColores.tenue)),
                      ]),
                    ),
                    if (!n.leida)
                      Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColores.acento, shape: BoxShape.circle)),
                  ]),
                );
              },
            ),
    );
  }
}
