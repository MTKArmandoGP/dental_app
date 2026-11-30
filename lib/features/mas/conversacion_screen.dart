import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/mensajes.dart';
import '../../state/base_providers.dart';
import '../../state/mensajes_provider.dart';

class ConversacionScreen extends ConsumerStatefulWidget {
  const ConversacionScreen({super.key, required this.conversacionId});
  final String conversacionId;

  @override
  ConsumerState<ConversacionScreen> createState() => _ConversacionScreenState();
}

class _ConversacionScreenState extends ConsumerState<ConversacionScreen> {
  final _texto = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(conversacionesProvider.notifier).marcarLeida(widget.conversacionId);
      _alFinal();
    });
  }

  @override
  void dispose() {
    _texto.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _alFinal() {
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  }

  void _enviar() {
    final t = _texto.text.trim();
    if (t.isEmpty) return;
    final autor = ref.read(sesionProvider)?.usuario.nombre ?? 'Recepción';
    final error = ref.read(conversacionesProvider.notifier).responder(widget.conversacionId, t, autor);
    if (error != null) {
      mostrarMensaje(context, error, error: true);
      return;
    }
    _texto.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) => _alFinal());
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(conversacionesProvider.select((l) => l.where((x) => x.id == widget.conversacionId).firstOrNull));
    if (c == null) return Scaffold(appBar: AppBar(), body: const Vacio(icono: Icons.chat_bubble_outline, mensaje: 'Conversación no encontrada'));
    final notifier = ref.read(conversacionesProvider.notifier);
    final esBot = c.modo == ModoConversacion.bot;

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.nombre, style: const TextStyle(fontSize: 17)),
          Text(telefono(c.telefono), style: const TextStyle(fontSize: 12.5, color: AppColores.tenue, fontWeight: FontWeight.w400)),
        ]),
        actions: [
          if (c.pacienteId != null)
            IconButton(
              tooltip: 'Ver paciente',
              icon: const Icon(Icons.person_outline),
              onPressed: () => context.go('/pacientes/${c.pacienteId}'),
            ),
        ],
      ),
      body: Column(children: [
        Container(
          width: double.infinity,
          color: esBot ? AppColores.azulClaro : AppColores.primarioClaro,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [
            Icon(esBot ? Icons.smart_toy_outlined : Icons.support_agent, size: 18, color: esBot ? AppColores.azul : AppColores.primario),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                esBot ? 'El bot de citas atiende esta conversación' : 'Recepción atiende esta conversación',
                style: TextStyle(fontSize: 13, color: esBot ? AppColores.azul : AppColores.primario, fontWeight: FontWeight.w600),
              ),
            ),
            TextButton(
              onPressed: () => esBot ? notifier.tomarConversacion(c.id) : notifier.devolverAlBot(c.id),
              child: Text(esBot ? 'Tomar' : 'Devolver al bot'),
            ),
          ]),
        ),
        Expanded(
          child: Container(
            color: const Color(0xFFEFE7DD),
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              itemCount: c.mensajes.length,
              itemBuilder: (context, i) => _Burbuja(mensaje: c.mensajes[i]),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: c.ventanaAbierta
                ? Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _texto,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(hintText: 'Responder como consultorio…'),
                        onSubmitted: (_) => _enviar(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(onPressed: _enviar, icon: const Icon(Icons.send)),
                  ])
                : const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text(
                      'La ventana de 24 h está cerrada. Solo se pueden enviar plantillas aprobadas por Meta '
                      '(recordatorios, avisos). Cuando el paciente escriba, podrás responder libremente.',
                      style: TextStyle(fontSize: 12.5, color: AppColores.tenue),
                      textAlign: TextAlign.center,
                    ),
                  ),
          ),
        ),
      ]),
    );
  }
}

class _Burbuja extends StatelessWidget {
  const _Burbuja({required this.mensaje});
  final MensajeWa mensaje;

  @override
  Widget build(BuildContext context) {
    final m = mensaje;
    final propio = !m.entrante;
    return Align(
      alignment: propio ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        child: Column(
          crossAxisAlignment: propio ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 2),
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
              decoration: BoxDecoration(
                color: propio ? const Color(0xFFD9FDD3) : Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (m.esPlantilla)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text('Plantilla', style: TextStyle(fontSize: 10.5, color: AppColores.tenue, fontWeight: FontWeight.w600)),
                    ),
                  Text(m.texto, style: const TextStyle(fontSize: 14.5, height: 1.35)),
                  const SizedBox(height: 2),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    if (propio && m.autor != null)
                      Text('${m.autor} · ', style: const TextStyle(fontSize: 10.5, color: Color(0xFF8696A0))),
                    Text(hora(m.fecha), style: const TextStyle(fontSize: 10.5, color: Color(0xFF8696A0))),
                    if (propio) ...[
                      const SizedBox(width: 3),
                      Icon(
                        m.estado == EstadoMensaje.enviado ? Icons.check : Icons.done_all,
                        size: 14,
                        color: m.estado == EstadoMensaje.leido ? const Color(0xFF53BDEB) : const Color(0xFF8696A0),
                      ),
                    ],
                  ]),
                ],
              ),
            ),
            for (final b in m.botones)
              Container(
                width: 220,
                margin: const EdgeInsets.only(bottom: 2),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: Text(b, style: const TextStyle(color: Color(0xFF027EB5), fontWeight: FontWeight.w500)),
              ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}
