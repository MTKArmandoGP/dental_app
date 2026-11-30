import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/mensajes.dart';
import '../../state/mensajes_provider.dart';

class ConversacionesScreen extends ConsumerWidget {
  const ConversacionesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = [...ref.watch(conversacionesProvider)]
      ..sort((a, b) => (b.ultimo?.fecha ?? DateTime(2000)).compareTo(a.ultimo?.fecha ?? DateTime(2000)));

    return Scaffold(
      appBar: AppBar(title: const Text('Mensajes de WhatsApp')),
      body: lista.isEmpty
          ? const Vacio(icono: Icons.chat_bubble_outline, mensaje: 'Sin conversaciones')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: lista.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final c = lista[i];
                final u = c.ultimo;
                return Tarjeta(
                  onTap: () => context.go('/mas/mensajes/${c.id}'),
                  child: Row(children: [
                    Avatar(c.nombre.split(' ').take(2).map((e) => e[0]).join(), color: AppColores.whatsapp),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(
                            child: Text(c.nombre,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: c.noLeidos > 0 ? FontWeight.w700 : FontWeight.w600)),
                          ),
                          if (u != null) Text(haceCuanto(u.fecha), style: const TextStyle(fontSize: 11.5, color: AppColores.tenue)),
                        ]),
                        const SizedBox(height: 2),
                        Text(
                          u == null ? '' : '${u.entrante ? '' : (u.autor == 'Bot' ? 'Bot: ' : 'Tú: ')}${u.texto}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: AppColores.tenue),
                        ),
                        const SizedBox(height: 4),
                        Row(children: [
                          c.ventanaAbierta
                              ? const Etiqueta('Ventana 24 h abierta', color: AppColores.exito, fondo: AppColores.exitoClaro)
                              : const Etiqueta('Solo plantillas', color: AppColores.tenue, fondo: AppColores.gris),
                          const SizedBox(width: 6),
                          c.modo == ModoConversacion.bot
                              ? const Etiqueta('Bot', color: AppColores.azul, fondo: AppColores.azulClaro, icono: Icons.smart_toy_outlined)
                              : const Etiqueta('Recepción', color: AppColores.primario, fondo: AppColores.primarioClaro, icono: Icons.person_outline),
                          const Spacer(),
                          if (c.noLeidos > 0) Badge.count(count: c.noLeidos, backgroundColor: AppColores.whatsapp),
                        ]),
                      ]),
                    ),
                  ]),
                );
              },
            ),
    );
  }
}
