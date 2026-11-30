class AlertaMedica {
  const AlertaMedica({required this.tipo, required this.detalle});

  /// alergia, enfermedad, medicamento, embarazo, otro
  final String tipo;
  final String detalle;

  String get texto => switch (tipo) {
        'alergia' => 'Alergia a ${detalle.toLowerCase()}',
        'medicamento' => 'Toma: $detalle',
        _ => detalle,
      };
}

enum EstadoPaciente { prospecto, activo, inactivo }

class Paciente {
  const Paciente({
    required this.id,
    required this.expediente,
    required this.nombre,
    required this.apellidoPaterno,
    this.apellidoMaterno,
    this.fechaNacimiento,
    this.sexo,
    this.telefono,
    this.correo,
    this.alertas = const [],
    this.optInWhatsapp = false,
    this.optInMarketing = false,
    this.responsableNombre,
    this.responsableParentesco,
    this.responsableTelefono,
    this.estado = EstadoPaciente.activo,
    this.doctorTratanteId,
    this.notas,
    required this.creadoEn,
  });

  final String id;
  final String expediente;
  final String nombre;
  final String apellidoPaterno;
  final String? apellidoMaterno;
  final DateTime? fechaNacimiento;
  final String? sexo;
  final String? telefono;
  final String? correo;
  final List<AlertaMedica> alertas;
  final bool optInWhatsapp;
  final bool optInMarketing;
  final String? responsableNombre;
  final String? responsableParentesco;
  final String? responsableTelefono;
  final EstadoPaciente estado;
  final String? doctorTratanteId;
  final String? notas;
  final DateTime creadoEn;

  String get nombreCompleto =>
      [nombre, apellidoPaterno, apellidoMaterno].where((e) => e != null && e.isNotEmpty).join(' ');

  String get nombreCorto => '$nombre $apellidoPaterno';

  String get iniciales =>
      '${nombre.isNotEmpty ? nombre[0] : ''}${apellidoPaterno.isNotEmpty ? apellidoPaterno[0] : ''}'.toUpperCase();

  int? get edad {
    final f = fechaNacimiento;
    if (f == null) return null;
    final hoy = DateTime.now();
    var e = hoy.year - f.year;
    if (hoy.month < f.month || (hoy.month == f.month && hoy.day < f.day)) e--;
    return e;
  }

  bool get esMenor => (edad ?? 99) < 18;

  /// A dónde se envían los WhatsApp (al responsable si es menor de edad).
  String? get telefonoNotificaciones => esMenor && responsableTelefono != null ? responsableTelefono : telefono;

  bool get puedeRecibirWhatsapp => optInWhatsapp && telefonoNotificaciones != null;

  Paciente copyWith({
    String? nombre,
    String? apellidoPaterno,
    String? apellidoMaterno,
    DateTime? fechaNacimiento,
    String? sexo,
    String? telefono,
    String? correo,
    List<AlertaMedica>? alertas,
    bool? optInWhatsapp,
    bool? optInMarketing,
    String? responsableNombre,
    String? responsableParentesco,
    String? responsableTelefono,
    EstadoPaciente? estado,
    String? doctorTratanteId,
    String? notas,
  }) =>
      Paciente(
        id: id,
        expediente: expediente,
        nombre: nombre ?? this.nombre,
        apellidoPaterno: apellidoPaterno ?? this.apellidoPaterno,
        apellidoMaterno: apellidoMaterno ?? this.apellidoMaterno,
        fechaNacimiento: fechaNacimiento ?? this.fechaNacimiento,
        sexo: sexo ?? this.sexo,
        telefono: telefono ?? this.telefono,
        correo: correo ?? this.correo,
        alertas: alertas ?? this.alertas,
        optInWhatsapp: optInWhatsapp ?? this.optInWhatsapp,
        optInMarketing: optInMarketing ?? this.optInMarketing,
        responsableNombre: responsableNombre ?? this.responsableNombre,
        responsableParentesco: responsableParentesco ?? this.responsableParentesco,
        responsableTelefono: responsableTelefono ?? this.responsableTelefono,
        estado: estado ?? this.estado,
        doctorTratanteId: doctorTratanteId ?? this.doctorTratanteId,
        notas: notas ?? this.notas,
        creadoEn: creadoEn,
      );
}
