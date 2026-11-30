import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/ids.dart';
import '../data/models/expediente.dart';
import 'base_providers.dart';

// ---------------------------------------------------------------------------
// Odontograma (pacienteId → registros)
// Con la API: GET/POST /pacientes/{id}/odontogramas
// ---------------------------------------------------------------------------

class OdontogramaNotifier extends Notifier<Map<String, List<RegistroDental>>> {
  @override
  Map<String, List<RegistroDental>> build() => {...ref.read(datosDemoProvider).odontogramas};

  List<RegistroDental> de(String pacienteId) => state[pacienteId] ?? const [];

  /// Marca o desmarca un hallazgo. Si ya existe el mismo hallazgo en esa superficie, lo quita.
  void alternar({
    required String pacienteId,
    required int pieza,
    required Superficie superficie,
    required Hallazgo hallazgo,
    EstadoHallazgo estado = EstadoHallazgo.existente,
  }) {
    final sup = hallazgo.porSuperficie ? superficie : Superficie.completa;
    final lista = [...de(pacienteId)];
    final i = lista.indexWhere((r) => r.pieza == pieza && r.superficie == sup && r.hallazgo == hallazgo);
    if (i >= 0) {
      lista.removeAt(i);
    } else {
      // Una pieza ausente no puede tener otros hallazgos
      if (hallazgo == Hallazgo.ausente) {
        lista.removeWhere((r) => r.pieza == pieza);
      } else {
        lista.removeWhere((r) => r.pieza == pieza && r.hallazgo == Hallazgo.ausente);
      }
      lista.add(RegistroDental(
        id: nuevoId('od'),
        pieza: pieza,
        superficie: sup,
        hallazgo: hallazgo,
        estado: estado,
        fecha: DateTime.now(),
      ));
    }
    state = {...state, pacienteId: lista};
  }

  void quitarDePieza(String pacienteId, int pieza) {
    state = {...state, pacienteId: de(pacienteId).where((r) => r.pieza != pieza).toList()};
  }

  /// Al terminar un tratamiento, los hallazgos planificados de esa pieza pasan a realizados.
  void marcarRealizado(String pacienteId, int pieza, Hallazgo? hallazgo) {
    final lista = [
      for (final r in de(pacienteId))
        r.pieza == pieza && r.estado == EstadoHallazgo.planificado && (hallazgo == null || r.hallazgo == hallazgo)
            ? r.copyWith(estado: EstadoHallazgo.realizado)
            : r,
    ];
    state = {...state, pacienteId: lista};
  }
}

final odontogramaProvider =
    NotifierProvider<OdontogramaNotifier, Map<String, List<RegistroDental>>>(OdontogramaNotifier.new);

final odontogramaPacienteProvider = Provider.family<List<RegistroDental>, String>(
  (ref, pacienteId) => ref.watch(odontogramaProvider)[pacienteId] ?? const [],
);

// ---------------------------------------------------------------------------
// Notas de evolución
// Con la API: CRUD /notas-evolucion y POST /notas-evolucion/{id}/firmar
// ---------------------------------------------------------------------------

class ErrorExpediente implements Exception {
  const ErrorExpediente(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

class NotasNotifier extends Notifier<List<NotaEvolucion>> {
  @override
  List<NotaEvolucion> build() => ref.read(datosDemoProvider).notas;

  NotaEvolucion guardar({
    String? id,
    required String pacienteId,
    required String doctorId,
    String? citaId,
    required String subjetivo,
    required String objetivo,
    required String analisis,
    required String plan,
    bool firmar = false,
    String? notaPadreId,
  }) {
    final ahora = DateTime.now();
    NotaEvolucion? existente;
    for (final n in state) {
      if (n.id == id) existente = n;
    }
    if (existente != null && existente.firmada) {
      throw const ErrorExpediente('La nota está firmada: agrega una adenda en lugar de modificarla.');
    }
    final nota = NotaEvolucion(
      id: existente?.id ?? nuevoId('n'),
      pacienteId: pacienteId,
      doctorId: doctorId,
      citaId: citaId,
      subjetivo: subjetivo.trim(),
      objetivo: objetivo.trim(),
      analisis: analisis.trim(),
      plan: plan.trim(),
      creadaEn: existente?.creadaEn ?? ahora,
      firmadaEn: firmar ? ahora : null,
      notaPadreId: notaPadreId ?? existente?.notaPadreId,
    );
    state = existente == null ? [...state, nota] : [for (final n in state) n.id == nota.id ? nota : n];
    return nota;
  }
}

final notasProvider = NotifierProvider<NotasNotifier, List<NotaEvolucion>>(NotasNotifier.new);

final notasPacienteProvider = Provider.family<List<NotaEvolucion>, String>((ref, pacienteId) {
  final lista = ref.watch(notasProvider).where((n) => n.pacienteId == pacienteId).toList()
    ..sort((a, b) => b.creadaEn.compareTo(a.creadaEn));
  return lista;
});

// ---------------------------------------------------------------------------
// Planes de tratamiento
// ---------------------------------------------------------------------------

class PlanesNotifier extends Notifier<List<PlanTratamiento>> {
  @override
  List<PlanTratamiento> build() => ref.read(datosDemoProvider).planes;

  PlanTratamiento? porId(String id) {
    for (final p in state) {
      if (p.id == id) return p;
    }
    return null;
  }

  PlanTratamiento? activoDe(String pacienteId) {
    for (final p in state) {
      if (p.pacienteId == pacienteId && p.estado != EstadoPlan.terminado && p.estado != EstadoPlan.rechazado) return p;
    }
    return null;
  }

  PlanTratamiento crear(String pacienteId, String doctorId) {
    final folio = state.fold<int>(0, (m, p) => p.folio > m ? p.folio : m) + 1;
    final plan = PlanTratamiento(
      id: nuevoId('pl'),
      folio: folio,
      pacienteId: pacienteId,
      doctorId: doctorId,
      creadoEn: DateTime.now(),
      vigenciaHasta: DateTime.now().add(const Duration(days: 60)),
    );
    state = [...state, plan];
    return plan;
  }

  void agregarPartida(String planId, PlanPartida partida) {
    final p = porId(planId);
    if (p == null) return;
    reemplazar(p.copyWith(partidas: [...p.partidas, partida]));
  }

  void cancelarPartida(String planId, String partidaId) {
    final p = porId(planId);
    if (p == null) return;
    reemplazar(p.copyWith(partidas: [
      for (final x in p.partidas) x.id == partidaId && x.sesionesRealizadas == 0 ? x.copyWith(estado: EstadoPartida.cancelado) : x,
    ]));
  }

  void cambiarEstado(String planId, EstadoPlan estado) {
    final p = porId(planId);
    if (p != null) reemplazar(p.copyWith(estado: estado));
  }

  void reemplazar(PlanTratamiento nuevo) {
    state = [for (final p in state) p.id == nuevo.id ? nuevo : p];
  }
}

final planesProvider = NotifierProvider<PlanesNotifier, List<PlanTratamiento>>(PlanesNotifier.new);

final planesPacienteProvider = Provider.family<List<PlanTratamiento>, String>((ref, pacienteId) {
  final lista = ref.watch(planesProvider).where((p) => p.pacienteId == pacienteId).toList()
    ..sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
  return lista;
});

// ---------------------------------------------------------------------------
// Archivos clínicos (radiografías y fotos)
// Con la API: POST /archivos (subida a Blob con URL firmada)
// ---------------------------------------------------------------------------

class ArchivosNotifier extends Notifier<List<ArchivoClinico>> {
  @override
  List<ArchivoClinico> build() => [...ref.read(datosDemoProvider).archivos];

  void agregar(ArchivoClinico a) => state = [a, ...state];
}

final archivosProvider = NotifierProvider<ArchivosNotifier, List<ArchivoClinico>>(ArchivosNotifier.new);

final archivosPacienteProvider = Provider.family<List<ArchivoClinico>, String>(
  (ref, pacienteId) => ref.watch(archivosProvider).where((a) => a.pacienteId == pacienteId).toList(),
);
