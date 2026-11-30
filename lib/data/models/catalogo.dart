/// Catálogos del consultorio: usuarios, doctores, sillones, tratamientos y horarios.
library;

enum Rol { titular, doctor, asistente, recepcion, contador }

enum Permiso {
  agendaGestionar,
  agendaVerTodos,
  pacienteGestionar,
  expedienteVer,
  expedienteEditar,
  planGestionar,
  cobroRegistrar,
  inventarioGestionar,
  inventarioConsumo,
  whatsappConversaciones,
  configuracion,
}

extension RolX on Rol {
  String get etiqueta => switch (this) {
        Rol.titular => 'Titular',
        Rol.doctor => 'Doctor',
        Rol.asistente => 'Asistente',
        Rol.recepcion => 'Recepción',
        Rol.contador => 'Contador',
      };

  /// Mismo reparto de permisos que crear_consultorio() en la base de datos.
  Set<Permiso> get permisos => switch (this) {
        Rol.titular => Permiso.values.toSet(),
        Rol.doctor => {
            Permiso.agendaGestionar,
            Permiso.agendaVerTodos,
            Permiso.pacienteGestionar,
            Permiso.expedienteVer,
            Permiso.expedienteEditar,
            Permiso.planGestionar,
            Permiso.inventarioConsumo,
            Permiso.whatsappConversaciones,
          },
        Rol.asistente => {
            Permiso.agendaVerTodos,
            Permiso.expedienteVer,
            Permiso.inventarioGestionar,
            Permiso.inventarioConsumo,
          },
        Rol.recepcion => {
            Permiso.agendaGestionar,
            Permiso.agendaVerTodos,
            Permiso.pacienteGestionar,
            Permiso.cobroRegistrar,
            Permiso.whatsappConversaciones,
          },
        Rol.contador => {Permiso.cobroRegistrar},
      };
}

class Usuario {
  const Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
    this.doctorId,
  });

  final String id;
  final String nombre;
  final String correo;
  final Rol rol;
  final String? doctorId;

  bool puede(Permiso p) => rol.permisos.contains(p);
}

enum CanalAvisos { whatsapp, push, ambos, ninguno }

extension CanalAvisosX on CanalAvisos {
  String get etiqueta => switch (this) {
        CanalAvisos.whatsapp => 'WhatsApp',
        CanalAvisos.push => 'Notificación en la app',
        CanalAvisos.ambos => 'WhatsApp y app',
        CanalAvisos.ninguno => 'Sin avisos',
      };
}

/// Rango de atención en minutos desde la medianoche (p. ej. 9:00–14:00 = 540–840).
typedef RangoHorario = ({int inicio, int fin});

class Doctor {
  const Doctor({
    required this.id,
    required this.nombre,
    required this.especialidad,
    required this.color,
    this.cedula,
    this.telefono,
    this.canalAvisos = CanalAvisos.push,
    this.comisionPorcentaje = 0,
    this.horario = const {},
  });

  final String id;
  final String nombre;
  final String especialidad;
  final int color;
  final String? cedula;
  final String? telefono;
  final CanalAvisos canalAvisos;
  final double comisionPorcentaje;

  /// Día ISO (1 = lunes … 7 = domingo) → rangos de atención.
  final Map<int, List<RangoHorario>> horario;

  String get nombreCorto {
    final partes = nombre.split(' ');
    return partes.length >= 3 ? '${partes[0]} ${partes[2]}' : nombre;
  }

  Doctor copyWith({CanalAvisos? canalAvisos}) => Doctor(
        id: id,
        nombre: nombre,
        especialidad: especialidad,
        color: color,
        cedula: cedula,
        telefono: telefono,
        canalAvisos: canalAvisos ?? this.canalAvisos,
        comisionPorcentaje: comisionPorcentaje,
        horario: horario,
      );
}

class Sillon {
  const Sillon({required this.id, required this.nombre});
  final String id;
  final String nombre;
}

class Tratamiento {
  const Tratamiento({
    required this.id,
    required this.clave,
    required this.nombre,
    required this.categoria,
    required this.duracionMin,
    required this.precio,
    this.porPieza = false,
    this.sesiones = 1,
    this.indicacionesPost,
    this.materiales = const {},
  });

  final String id;
  final String clave;
  final String nombre;
  final String categoria;
  final int duracionMin;
  final double precio;
  final bool porPieza;
  final int sesiones;
  final String? indicacionesPost;

  /// materialId → cantidad que consume cada sesión.
  final Map<String, double> materiales;
}
