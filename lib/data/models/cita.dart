enum EstadoCita { agendada, confirmada, reagendada, enSala, enConsulta, atendida, cancelada, noAsistio }

extension EstadoCitaX on EstadoCita {
  String get etiqueta => switch (this) {
        EstadoCita.agendada => 'Agendada',
        EstadoCita.confirmada => 'Confirmada',
        EstadoCita.reagendada => 'Reagendada',
        EstadoCita.enSala => 'Llegó',
        EstadoCita.enConsulta => 'En consulta',
        EstadoCita.atendida => 'Atendida',
        EstadoCita.cancelada => 'Cancelada',
        EstadoCita.noAsistio => 'No asistió',
      };

  /// Las citas vigentes ocupan el horario del doctor y del sillón.
  bool get ocupaHorario =>
      this != EstadoCita.cancelada && this != EstadoCita.reagendada && this != EstadoCita.noAsistio;

  bool get esFinal => this == EstadoCita.atendida || this == EstadoCita.cancelada || this == EstadoCita.reagendada;

  /// Mismas transiciones que el trigger tg_cita_validar_estado de la base.
  List<EstadoCita> get siguientesPermitidos => switch (this) {
        EstadoCita.agendada => const [
            EstadoCita.confirmada,
            EstadoCita.cancelada,
            EstadoCita.reagendada,
            EstadoCita.enSala,
            EstadoCita.noAsistio,
          ],
        EstadoCita.confirmada => const [
            EstadoCita.enSala,
            EstadoCita.cancelada,
            EstadoCita.reagendada,
            EstadoCita.noAsistio,
          ],
        EstadoCita.enSala => const [EstadoCita.enConsulta, EstadoCita.cancelada],
        EstadoCita.enConsulta => const [EstadoCita.atendida],
        EstadoCita.noAsistio => const [EstadoCita.enSala],
        _ => const [],
      };
}

enum OrigenCita { recepcion, app, whatsapp }

extension OrigenCitaX on OrigenCita {
  String get etiqueta => switch (this) {
        OrigenCita.recepcion => 'Recepción',
        OrigenCita.app => 'App',
        OrigenCita.whatsapp => 'WhatsApp',
      };
}

class EventoCita {
  const EventoCita({required this.fecha, required this.descripcion, this.usuario});
  final DateTime fecha;
  final String descripcion;
  final String? usuario;
}

class Cita {
  const Cita({
    required this.id,
    required this.pacienteId,
    required this.doctorId,
    required this.inicio,
    required this.fin,
    this.sillonId,
    this.tratamientoId,
    this.motivo,
    this.estado = EstadoCita.agendada,
    this.origen = OrigenCita.recepcion,
    this.confirmadaEn,
    this.confirmacionCanal,
    this.recordatoriosEnviados = 0,
    this.motivoCancelacion,
    this.citaOrigenId,
    this.notas,
    this.historial = const [],
  });

  final String id;
  final String pacienteId;
  final String doctorId;
  final String? sillonId;
  final String? tratamientoId;
  final String? motivo;
  final DateTime inicio;
  final DateTime fin;
  final EstadoCita estado;
  final OrigenCita origen;
  final DateTime? confirmadaEn;
  final String? confirmacionCanal;
  final int recordatoriosEnviados;
  final String? motivoCancelacion;
  final String? citaOrigenId;
  final String? notas;
  final List<EventoCita> historial;

  Duration get duracion => fin.difference(inicio);

  bool traslapa(DateTime otroInicio, DateTime otroFin) => inicio.isBefore(otroFin) && otroInicio.isBefore(fin);

  /// Se envió recordatorio y el paciente no ha contestado.
  bool get sinRespuesta => estado == EstadoCita.agendada && recordatoriosEnviados > 0;

  Cita copyWith({
    DateTime? inicio,
    DateTime? fin,
    String? doctorId,
    String? sillonId,
    EstadoCita? estado,
    DateTime? confirmadaEn,
    String? confirmacionCanal,
    int? recordatoriosEnviados,
    String? motivoCancelacion,
    String? notas,
    List<EventoCita>? historial,
  }) =>
      Cita(
        id: id,
        pacienteId: pacienteId,
        doctorId: doctorId ?? this.doctorId,
        sillonId: sillonId ?? this.sillonId,
        tratamientoId: tratamientoId,
        motivo: motivo,
        inicio: inicio ?? this.inicio,
        fin: fin ?? this.fin,
        estado: estado ?? this.estado,
        origen: origen,
        confirmadaEn: confirmadaEn ?? this.confirmadaEn,
        confirmacionCanal: confirmacionCanal ?? this.confirmacionCanal,
        recordatoriosEnviados: recordatoriosEnviados ?? this.recordatoriosEnviados,
        motivoCancelacion: motivoCancelacion ?? this.motivoCancelacion,
        citaOrigenId: citaOrigenId,
        notas: notas ?? this.notas,
        historial: historial ?? this.historial,
      );
}
