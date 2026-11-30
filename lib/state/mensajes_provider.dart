import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/ids.dart';
import '../data/models/mensajes.dart';
import 'avisos_provider.dart';
import 'base_providers.dart';

/// Conversaciones de WhatsApp del consultorio.
/// Con la API: GET /conversaciones, POST /conversaciones/{id}/mensajes y eventos por WebSocket.
class ConversacionesNotifier extends Notifier<List<Conversacion>> {
  @override
  List<Conversacion> build() => ref.read(datosDemoProvider).conversaciones;

  Conversacion? porId(String id) {
    for (final c in state) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Registra un mensaje que el sistema mandó (plantilla o respuesta automática).
  void registrarEnvio({
    required String telefono,
    required String nombre,
    String? pacienteId,
    required String texto,
    List<String> botones = const [],
    bool esPlantilla = true,
  }) {
    final mensaje = MensajeWa(
      id: nuevoId('wa'),
      entrante: false,
      texto: texto,
      fecha: DateTime.now(),
      botones: botones,
      esPlantilla: esPlantilla,
      autor: esPlantilla ? null : 'Bot',
    );
    final existente = state.where((c) => c.telefono == telefono).toList();
    if (existente.isEmpty) {
      state = [
        Conversacion(id: nuevoId('cv'), telefono: telefono, nombre: nombre, pacienteId: pacienteId, mensajes: [mensaje]),
        ...state,
      ];
    } else {
      final c = existente.first;
      state = [
        c.copyWith(mensajes: [...c.mensajes, mensaje]),
        ...state.where((x) => x.id != c.id),
      ];
    }
  }

  /// Mensaje que llega del paciente (webhook de WhatsApp). Abre la ventana de 24 h.
  Conversacion registrarEntrante({
    required String telefono,
    required String nombre,
    String? pacienteId,
    required String texto,
  }) {
    final m = MensajeWa(id: nuevoId('wa'), entrante: true, texto: texto, fecha: DateTime.now(), estado: EstadoMensaje.recibido);
    final existente = state.where((c) => c.telefono == telefono).toList();
    final Conversacion c;
    if (existente.isEmpty) {
      c = Conversacion(id: nuevoId('cv'), telefono: telefono, nombre: nombre, pacienteId: pacienteId, mensajes: [m], noLeidos: 1);
      state = [c, ...state];
    } else {
      final e = existente.first;
      c = e.copyWith(mensajes: [...e.mensajes, m], noLeidos: e.noLeidos + 1);
      state = [c, ...state.where((x) => x.id != e.id)];
    }
    return c;
  }

  /// Respuesta escrita por una persona del consultorio (solo con la ventana de 24 h abierta).
  String? responder(String conversacionId, String texto, String autor) {
    final c = porId(conversacionId);
    if (c == null) return 'Conversación no encontrada';
    if (!c.ventanaAbierta) {
      return 'La ventana de 24 h está cerrada: solo se pueden enviar plantillas aprobadas.';
    }
    final m = MensajeWa(id: nuevoId('wa'), entrante: false, texto: texto, fecha: DateTime.now(), autor: autor);
    _reemplazar(c.copyWith(mensajes: [...c.mensajes, m], modo: ModoConversacion.humano));
    return null;
  }

  void tomarConversacion(String id) {
    final c = porId(id);
    if (c != null) _reemplazar(c.copyWith(modo: ModoConversacion.humano));
  }

  void devolverAlBot(String id) {
    final c = porId(id);
    if (c != null) _reemplazar(c.copyWith(modo: ModoConversacion.bot));
  }

  void marcarLeida(String id) {
    final c = porId(id);
    if (c != null && c.noLeidos > 0) _reemplazar(c.copyWith(noLeidos: 0));
  }

  void _reemplazar(Conversacion nueva) {
    state = [for (final c in state) c.id == nueva.id ? nueva : c];
  }
}

final conversacionesProvider =
    NotifierProvider<ConversacionesNotifier, List<Conversacion>>(ConversacionesNotifier.new);

final mensajesNoLeidosProvider = Provider<int>(
  (ref) => ref.watch(conversacionesProvider).fold<int>(0, (s, c) => s + c.noLeidos),
);

/// Notificaciones internas (push) para doctores y personal.
class NotificacionesNotifier extends Notifier<List<Notificacion>> {
  @override
  List<Notificacion> build() => ref.read(datosDemoProvider).notificaciones;

  /// Agrega la notificación a la bandeja de la app y la muestra en el sistema (barra del teléfono).
  void agregar(TipoNotificacion tipo, String titulo, String cuerpo, {String? ruta}) {
    state = [
      Notificacion(id: nuevoId('nt'), tipo: tipo, titulo: titulo, cuerpo: cuerpo, fecha: DateTime.now(), ruta: ruta),
      ...state,
    ];
    ref.read(mostrarAvisoProvider)(titulo, cuerpo, ruta);
  }

  void marcarLeida(String id) {
    state = [for (final n in state) n.id == id ? n.marcarLeida() : n];
  }

  void marcarTodas() {
    state = [for (final n in state) n.marcarLeida()];
  }
}

final notificacionesProvider =
    NotifierProvider<NotificacionesNotifier, List<Notificacion>>(NotificacionesNotifier.new);

final notificacionesPendientesProvider = Provider<int>(
  (ref) => ref.watch(notificacionesProvider).where((n) => !n.leida).length,
);
