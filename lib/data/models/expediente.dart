/// Expediente clínico: odontograma, notas de evolución, planes de tratamiento y archivos.
library;

/// Superficies dentales. O = oclusal/incisal, M = mesial, D = distal,
/// V = vestibular/bucal, L = lingual/palatino, completa = toda la pieza.
enum Superficie { o, m, d, v, l, completa }

extension SuperficieX on Superficie {
  String get clave => switch (this) {
        Superficie.o => 'O',
        Superficie.m => 'M',
        Superficie.d => 'D',
        Superficie.v => 'V',
        Superficie.l => 'L',
        Superficie.completa => 'completa',
      };

  String get nombre => switch (this) {
        Superficie.o => 'Oclusal',
        Superficie.m => 'Mesial',
        Superficie.d => 'Distal',
        Superficie.v => 'Vestibular',
        Superficie.l => 'Lingual / palatino',
        Superficie.completa => 'Pieza completa',
      };
}

enum Hallazgo {
  caries,
  resina,
  amalgama,
  sellador,
  incrustacion,
  corona,
  endodoncia,
  implante,
  protesis,
  fractura,
  extraccionIndicada,
  ausente,
}

extension HallazgoX on Hallazgo {
  String get etiqueta => switch (this) {
        Hallazgo.caries => 'Caries',
        Hallazgo.resina => 'Resina',
        Hallazgo.amalgama => 'Amalgama',
        Hallazgo.sellador => 'Sellador',
        Hallazgo.incrustacion => 'Incrustación',
        Hallazgo.corona => 'Corona',
        Hallazgo.endodoncia => 'Endodoncia',
        Hallazgo.implante => 'Implante',
        Hallazgo.protesis => 'Prótesis',
        Hallazgo.fractura => 'Fractura',
        Hallazgo.extraccionIndicada => 'Extracción indicada',
        Hallazgo.ausente => 'Ausente',
      };

  /// true = se marca sobre una superficie; false = afecta la pieza completa.
  bool get porSuperficie => switch (this) {
        Hallazgo.caries ||
        Hallazgo.resina ||
        Hallazgo.amalgama ||
        Hallazgo.sellador ||
        Hallazgo.incrustacion ||
        Hallazgo.fractura =>
          true,
        _ => false,
      };

  /// Color ARGB usado en el odontograma.
  int get color => switch (this) {
        Hallazgo.caries => 0xFFE05252,
        Hallazgo.fractura => 0xFFB83232,
        Hallazgo.resina => 0xFF4C7BE0,
        Hallazgo.amalgama => 0xFF6B7C87,
        Hallazgo.incrustacion => 0xFF2F5FB8,
        Hallazgo.sellador => 0xFF2E9E6A,
        Hallazgo.corona => 0xFF8B5CF6,
        Hallazgo.endodoncia => 0xFFE6A100,
        Hallazgo.implante => 0xFF0E7C86,
        Hallazgo.protesis => 0xFF0B3B45,
        Hallazgo.extraccionIndicada => 0xFFE05252,
        Hallazgo.ausente => 0xFF1B2A33,
      };
}

enum EstadoHallazgo { existente, planificado, realizado }

class RegistroDental {
  const RegistroDental({
    required this.id,
    required this.pieza,
    required this.superficie,
    required this.hallazgo,
    this.estado = EstadoHallazgo.existente,
    this.notas,
    required this.fecha,
  });

  final String id;
  final int pieza;
  final Superficie superficie;
  final Hallazgo hallazgo;
  final EstadoHallazgo estado;
  final String? notas;
  final DateTime fecha;

  RegistroDental copyWith({EstadoHallazgo? estado}) => RegistroDental(
        id: id,
        pieza: pieza,
        superficie: superficie,
        hallazgo: hallazgo,
        estado: estado ?? this.estado,
        notas: notas,
        fecha: fecha,
      );
}

/// Nomenclatura FDI. Permanentes: 11–48. Temporales: 51–85.
class Fdi {
  static const superiorDerecho = [18, 17, 16, 15, 14, 13, 12, 11];
  static const superiorIzquierdo = [21, 22, 23, 24, 25, 26, 27, 28];
  static const inferiorDerecho = [48, 47, 46, 45, 44, 43, 42, 41];
  static const inferiorIzquierdo = [31, 32, 33, 34, 35, 36, 37, 38];

  static const temporalSupDer = [55, 54, 53, 52, 51];
  static const temporalSupIzq = [61, 62, 63, 64, 65];
  static const temporalInfDer = [85, 84, 83, 82, 81];
  static const temporalInfIzq = [71, 72, 73, 74, 75];

  static bool esValida(int p) {
    final c = p ~/ 10, n = p % 10;
    return (c >= 1 && c <= 4 && n >= 1 && n <= 8) || (c >= 5 && c <= 8 && n >= 1 && n <= 5);
  }

  static int cuadrante(int p) => p ~/ 10;
  static bool esSuperior(int p) => const {1, 2, 5, 6}.contains(cuadrante(p));

  /// En el dibujo, los cuadrantes derechos del paciente (1, 4, 5, 8) quedan a la izquierda,
  /// por eso su cara mesial (hacia la línea media) es el lado derecho del cuadro.
  static bool mesialALaDerecha(int p) => const {1, 4, 5, 8}.contains(cuadrante(p));

  static String nombre(int p) {
    final n = p % 10;
    final temporal = cuadrante(p) >= 5;
    final arcada = esSuperior(p) ? 'superior' : 'inferior';
    final lado = const {1, 4, 5, 8}.contains(cuadrante(p)) ? 'derecho' : 'izquierdo';
    final tipo = temporal
        ? switch (n) { 1 => 'Incisivo central', 2 => 'Incisivo lateral', 3 => 'Canino', 4 => 'Primer molar', _ => 'Segundo molar' }
        : switch (n) {
            1 => 'Incisivo central',
            2 => 'Incisivo lateral',
            3 => 'Canino',
            4 => 'Primer premolar',
            5 => 'Segundo premolar',
            6 => 'Primer molar',
            7 => 'Segundo molar',
            _ => 'Tercer molar',
          };
    return '$tipo $arcada $lado${temporal ? ' (temporal)' : ''}';
  }
}

class NotaEvolucion {
  const NotaEvolucion({
    required this.id,
    required this.pacienteId,
    required this.doctorId,
    required this.creadaEn,
    this.citaId,
    this.subjetivo = '',
    this.objetivo = '',
    this.analisis = '',
    this.plan = '',
    this.firmadaEn,
    this.notaPadreId,
  });

  final String id;
  final String pacienteId;
  final String doctorId;
  final String? citaId;
  final String subjetivo;
  final String objetivo;
  final String analisis;
  final String plan;
  final DateTime creadaEn;
  final DateTime? firmadaEn;
  final String? notaPadreId;

  bool get firmada => firmadaEn != null;
  bool get esAdenda => notaPadreId != null;

  String get resumen {
    final t = [analisis, subjetivo, plan].firstWhere((e) => e.trim().isNotEmpty, orElse: () => 'Sin contenido');
    return t.length > 120 ? '${t.substring(0, 117)}…' : t;
  }
}

enum EstadoPlan { propuesto, aceptado, enCurso, terminado, rechazado }

extension EstadoPlanX on EstadoPlan {
  String get etiqueta => switch (this) {
        EstadoPlan.propuesto => 'Propuesto',
        EstadoPlan.aceptado => 'Aceptado',
        EstadoPlan.enCurso => 'En curso',
        EstadoPlan.terminado => 'Terminado',
        EstadoPlan.rechazado => 'Rechazado',
      };
}

enum EstadoPartida { pendiente, enProceso, realizado, cancelado }

extension EstadoPartidaX on EstadoPartida {
  String get etiqueta => switch (this) {
        EstadoPartida.pendiente => 'Pendiente',
        EstadoPartida.enProceso => 'En proceso',
        EstadoPartida.realizado => 'Realizado',
        EstadoPartida.cancelado => 'Cancelado',
      };
}

class PlanPartida {
  const PlanPartida({
    required this.id,
    required this.tratamientoId,
    required this.precio,
    this.doctorId,
    this.pieza,
    this.superficies = const [],
    this.fase = 1,
    this.descuento = 0,
    this.sesionesTotales = 1,
    this.sesionesRealizadas = 0,
    this.estado = EstadoPartida.pendiente,
  });

  final String id;
  final String tratamientoId;
  final String? doctorId;
  final int? pieza;
  final List<Superficie> superficies;
  final int fase;
  final double precio;
  final double descuento;
  final int sesionesTotales;
  final int sesionesRealizadas;
  final EstadoPartida estado;

  double get total => precio - descuento;
  bool get abierta => estado == EstadoPartida.pendiente || estado == EstadoPartida.enProceso;

  PlanPartida copyWith({int? sesionesRealizadas, EstadoPartida? estado, double? descuento}) => PlanPartida(
        id: id,
        tratamientoId: tratamientoId,
        doctorId: doctorId,
        pieza: pieza,
        superficies: superficies,
        fase: fase,
        precio: precio,
        descuento: descuento ?? this.descuento,
        sesionesTotales: sesionesTotales,
        sesionesRealizadas: sesionesRealizadas ?? this.sesionesRealizadas,
        estado: estado ?? this.estado,
      );
}

class PlanTratamiento {
  const PlanTratamiento({
    required this.id,
    required this.folio,
    required this.pacienteId,
    required this.doctorId,
    required this.creadoEn,
    this.estado = EstadoPlan.propuesto,
    this.partidas = const [],
    this.vigenciaHasta,
  });

  final String id;
  final int folio;
  final String pacienteId;
  final String doctorId;
  final DateTime creadoEn;
  final EstadoPlan estado;
  final List<PlanPartida> partidas;
  final DateTime? vigenciaHasta;

  double get total => partidas.where((p) => p.estado != EstadoPartida.cancelado).fold<double>(0, (s, p) => s + p.total);
  int get realizadas => partidas.where((p) => p.estado == EstadoPartida.realizado).length;
  int get vigentes => partidas.where((p) => p.estado != EstadoPartida.cancelado).length;
  double get avance => vigentes == 0 ? 0 : realizadas / vigentes;

  PlanTratamiento copyWith({EstadoPlan? estado, List<PlanPartida>? partidas}) => PlanTratamiento(
        id: id,
        folio: folio,
        pacienteId: pacienteId,
        doctorId: doctorId,
        creadoEn: creadoEn,
        estado: estado ?? this.estado,
        partidas: partidas ?? this.partidas,
        vigenciaHasta: vigenciaHasta,
      );
}

enum TipoArchivo { radiografiaPeriapical, radiografiaPanoramica, fotoIntraoral, fotoExtraoral, documento }

extension TipoArchivoX on TipoArchivo {
  String get etiqueta => switch (this) {
        TipoArchivo.radiografiaPeriapical => 'Radiografía periapical',
        TipoArchivo.radiografiaPanoramica => 'Radiografía panorámica',
        TipoArchivo.fotoIntraoral => 'Foto intraoral',
        TipoArchivo.fotoExtraoral => 'Foto extraoral',
        TipoArchivo.documento => 'Documento',
      };
}

class ArchivoClinico {
  const ArchivoClinico({
    required this.id,
    required this.pacienteId,
    required this.tipo,
    required this.fecha,
    this.rutaLocal,
    this.descripcion,
    this.pieza,
  });

  final String id;
  final String pacienteId;
  final TipoArchivo tipo;
  final DateTime fecha;

  /// Ruta del archivo en el teléfono (antes de subirlo al almacenamiento).
  final String? rutaLocal;
  final String? descripcion;
  final int? pieza;
}
