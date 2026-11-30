enum ModoConversacion { bot, humano }

enum EstadoMensaje { enviado, entregado, leido, fallido, recibido }

class MensajeWa {
  const MensajeWa({
    required this.id,
    required this.entrante,
    required this.texto,
    required this.fecha,
    this.estado = EstadoMensaje.enviado,
    this.botones = const [],
    this.esPlantilla = false,
    this.autor,
  });

  final String id;
  final bool entrante;
  final String texto;
  final DateTime fecha;
  final EstadoMensaje estado;

  /// Botones de respuesta rápida o de lista mostrados bajo el mensaje.
  final List<String> botones;
  final bool esPlantilla;

  /// "Bot" o el nombre de quien respondió desde el consultorio.
  final String? autor;
}

class Conversacion {
  const Conversacion({
    required this.id,
    required this.telefono,
    required this.nombre,
    this.pacienteId,
    this.modo = ModoConversacion.bot,
    this.mensajes = const [],
    this.noLeidos = 0,
  });

  final String id;
  final String telefono;
  final String nombre;
  final String? pacienteId;
  final ModoConversacion modo;
  final List<MensajeWa> mensajes;
  final int noLeidos;

  DateTime? get ultimoEntrante {
    for (final m in mensajes.reversed) {
      if (m.entrante) return m.fecha;
    }
    return null;
  }

  /// Ventana de servicio de 24 h de WhatsApp: se pueden mandar mensajes libres.
  bool get ventanaAbierta {
    final u = ultimoEntrante;
    return u != null && DateTime.now().difference(u) < const Duration(hours: 24);
  }

  MensajeWa? get ultimo => mensajes.isEmpty ? null : mensajes.last;

  Conversacion copyWith({ModoConversacion? modo, List<MensajeWa>? mensajes, int? noLeidos}) => Conversacion(
        id: id,
        telefono: telefono,
        nombre: nombre,
        pacienteId: pacienteId,
        modo: modo ?? this.modo,
        mensajes: mensajes ?? this.mensajes,
        noLeidos: noLeidos ?? this.noLeidos,
      );
}

enum TipoNotificacion { citaNueva, citaConfirmada, citaCancelada, inventario, mensaje, sistema }

class Notificacion {
  const Notificacion({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.cuerpo,
    required this.fecha,
    this.leida = false,
    this.ruta,
  });

  final String id;
  final TipoNotificacion tipo;
  final String titulo;
  final String cuerpo;
  final DateTime fecha;
  final bool leida;

  /// Pantalla a la que lleva al tocarla.
  final String? ruta;

  Notificacion marcarLeida() =>
      Notificacion(id: id, tipo: tipo, titulo: titulo, cuerpo: cuerpo, fecha: fecha, leida: true, ruta: ruta);
}
