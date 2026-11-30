import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/ids.dart';
import '../core/utils/formato.dart';
import '../data/models/inventario.dart';
import '../data/models/mensajes.dart';
import 'base_providers.dart';
import 'mensajes_provider.dart';

class EstadoInventario {
  const EstadoInventario({required this.materiales, required this.lotes, required this.movimientos});
  final List<MaterialDental> materiales;
  final List<Lote> lotes;
  final List<MovimientoInventario> movimientos;

  EstadoInventario copyWith({List<MaterialDental>? materiales, List<Lote>? lotes, List<MovimientoInventario>? movimientos}) =>
      EstadoInventario(
        materiales: materiales ?? this.materiales,
        lotes: lotes ?? this.lotes,
        movimientos: movimientos ?? this.movimientos,
      );

  double existencia(String materialId, {String? loteId}) => movimientos
      .where((m) => m.materialId == materialId && (loteId == null || m.loteId == loteId))
      .fold<double>(0, (s, m) => s + m.cantidad);

  List<Lote> lotesDe(String materialId) => lotes.where((l) => l.materialId == materialId).toList();
}

/// Inventario por movimientos (kárdex), igual que en la base: la existencia se calcula.
/// Con la API: GET /existencias, POST /movimientos.
class InventarioNotifier extends Notifier<EstadoInventario> {
  @override
  EstadoInventario build() {
    final d = ref.read(datosDemoProvider);
    return EstadoInventario(materiales: d.materiales, lotes: d.lotes, movimientos: d.movimientos);
  }

  MaterialDental? porId(String id) {
    for (final m in state.materiales) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// Busca por código de barras o por código interno (lo que devuelve el lector).
  MaterialDental? porCodigo(String codigo) {
    final c = codigo.trim().toUpperCase();
    if (c.isEmpty) return null;
    for (final m in state.materiales) {
      if (m.codigoBarras?.toUpperCase() == c || m.codigo.toUpperCase() == c) return m;
    }
    return null;
  }

  /// Valida que el código interno y el de barras no estén usados por otro material.
  String? validarCodigos({required String codigo, String? codigoBarras, String? exceptoId}) {
    for (final m in state.materiales) {
      if (m.id == exceptoId) continue;
      if (m.codigo.toUpperCase() == codigo.trim().toUpperCase()) return 'El código ${m.codigo} ya es de "${m.nombre}"';
      final cb = codigoBarras?.trim();
      if (cb != null && cb.isNotEmpty && m.codigoBarras == cb) return 'El código de barras ya es de "${m.nombre}"';
    }
    return null;
  }

  /// Alta de material con existencia inicial opcional.
  /// Con la API: POST /materiales y POST /movimientos.
  MaterialDental crearMaterial(
    MaterialDental datos, {
    double existenciaInicial = 0,
    String? lote,
    DateTime? caducidad,
  }) {
    final error = validarCodigos(codigo: datos.codigo, codigoBarras: datos.codigoBarras);
    if (error != null) throw ArgumentError(error);
    final nuevo = MaterialDental(
      id: nuevoId('m'),
      codigo: datos.codigo.trim().toUpperCase(),
      nombre: datos.nombre.trim(),
      categoria: datos.categoria,
      unidad: datos.unidad,
      minimo: datos.minimo,
      maximo: datos.maximo,
      costo: datos.costo,
      controlaLote: datos.controlaLote,
      proveedor: datos.proveedor,
      codigoBarras: (datos.codigoBarras?.trim().isEmpty ?? true) ? null : datos.codigoBarras!.trim(),
    );
    state = state.copyWith(materiales: [...state.materiales, nuevo]);
    if (existenciaInicial > 0) {
      registrar(
        materialId: nuevo.id,
        tipo: TipoMovimiento.entrada,
        cantidad: existenciaInicial,
        nuevoLoteNumero: nuevo.controlaLote ? (lote ?? 'INICIAL') : null,
        nuevoLoteCaducidad: nuevo.controlaLote ? caducidad : null,
        notas: 'Existencia inicial',
      );
    }
    return nuevo;
  }

  void actualizarMaterial(MaterialDental m) {
    final error = validarCodigos(codigo: m.codigo, codigoBarras: m.codigoBarras, exceptoId: m.id);
    if (error != null) throw ArgumentError(error);
    state = state.copyWith(materiales: [for (final x in state.materiales) x.id == m.id ? m : x]);
  }

  void registrar({
    required String materialId,
    required TipoMovimiento tipo,
    required double cantidad,
    String? loteId,
    String? nuevoLoteNumero,
    DateTime? nuevoLoteCaducidad,
    String? notas,
  }) {
    if (cantidad == 0) throw ArgumentError('La cantidad no puede ser cero');
    final antes = {materialId: state.existencia(materialId)};
    var lotes = state.lotes;
    var lote = loteId;
    if (nuevoLoteNumero != null && nuevoLoteNumero.trim().isNotEmpty) {
      final l = Lote(id: nuevoId('l'), materialId: materialId, numero: nuevoLoteNumero.trim(), caducidad: nuevoLoteCaducidad);
      lotes = [...lotes, l];
      lote = l.id;
    }
    // Entradas suman; consumo y merma restan; el ajuste respeta el signo capturado.
    final signo = switch (tipo) {
      TipoMovimiento.entrada => cantidad.abs(),
      TipoMovimiento.consumo || TipoMovimiento.merma => -cantidad.abs(),
      TipoMovimiento.ajuste => cantidad,
    };
    final mov = MovimientoInventario(
      id: nuevoId('mv'),
      materialId: materialId,
      loteId: lote,
      tipo: tipo,
      cantidad: signo,
      fecha: DateTime.now(),
      notas: notas,
      referencia: ref.read(sesionProvider)?.usuario.nombre,
    );
    state = state.copyWith(lotes: lotes, movimientos: [...state.movimientos, mov]);
    _avisarSiBajoMinimo(antes);
  }

  /// Notifica cuando un material cruza por debajo de su mínimo (no en cada consumo).
  void _avisarSiBajoMinimo(Map<String, double> antes) {
    for (final e in antes.entries) {
      final m = porId(e.key);
      if (m == null || m.minimo <= 0) continue;
      final despues = state.existencia(e.key);
      if (e.value >= m.minimo && despues < m.minimo) {
        ref.read(notificacionesProvider.notifier).agregar(
              TipoNotificacion.inventario,
              'Inventario bajo',
              '${m.nombre}: quedan ${cantidad(despues)} ${m.unidad}s (mínimo ${cantidad(m.minimo)})',
              ruta: '/inventario/${m.id}',
            );
      }
    }
  }

  /// Descuenta materiales tomando primero el lote vigente con caducidad más próxima (FEFO).
  void consumir(Map<String, double> materiales, String referencia) {
    final nuevos = <MovimientoInventario>[];
    final antes = {for (final id in materiales.keys) id: state.existencia(id)};
    final hoy = DateTime.now();
    var actual = state;
    for (final entrada in materiales.entries) {
      var falta = entrada.value;
      final lotes = actual.lotesDe(entrada.key)
          .where((l) => l.caducidad == null || !l.caducidad!.isBefore(DateTime(hoy.year, hoy.month, hoy.day)))
          .toList()
        ..sort((a, b) {
          if (a.caducidad == null) return 1;
          if (b.caducidad == null) return -1;
          return a.caducidad!.compareTo(b.caducidad!);
        });
      for (final l in lotes) {
        if (falta <= 0) break;
        final disponible = actual.existencia(entrada.key, loteId: l.id);
        if (disponible <= 0) continue;
        final toma = falta < disponible ? falta : disponible;
        final m = MovimientoInventario(
          id: nuevoId('mv'), materialId: entrada.key, loteId: l.id, tipo: TipoMovimiento.consumo,
          cantidad: -toma, fecha: hoy, referencia: referencia,
        );
        nuevos.add(m);
        actual = actual.copyWith(movimientos: [...actual.movimientos, m]);
        falta -= toma;
      }
      if (falta > 0) {
        // Sin lote o sin existencia suficiente: se registra igual (queda en negativo y genera alerta).
        final m = MovimientoInventario(
          id: nuevoId('mv'), materialId: entrada.key, tipo: TipoMovimiento.consumo, cantidad: -falta, fecha: hoy,
          referencia: referencia, notas: 'Sin existencia suficiente en lotes vigentes',
        );
        nuevos.add(m);
        actual = actual.copyWith(movimientos: [...actual.movimientos, m]);
      }
    }
    if (nuevos.isNotEmpty) {
      state = actual;
      _avisarSiBajoMinimo(antes);
    }
  }
}

final inventarioProvider = NotifierProvider<InventarioNotifier, EstadoInventario>(InventarioNotifier.new);

/// Existencia y alertas por material (equivale a la vista v_existencia).
final existenciasProvider = Provider<List<ExistenciaMaterial>>((ref) {
  final inv = ref.watch(inventarioProvider);
  final hoy = DateTime.now();
  final limite = DateTime(hoy.year, hoy.month, hoy.day).add(const Duration(days: 30));
  return [for (final m in inv.materiales) calcularExistencia(inv, m, limite)];
});

ExistenciaMaterial calcularExistencia(EstadoInventario inv, MaterialDental m, DateTime limiteCaducidad) {
  final cantidad = inv.existencia(m.id);
  DateTime? cad;
  String? loteNum;
  for (final l in inv.lotesDe(m.id)) {
    final c = l.caducidad;
    if (c == null || inv.existencia(m.id, loteId: l.id) <= 0) continue;
    if (cad == null || c.isBefore(cad)) {
      cad = c;
      loteNum = l.numero;
    }
  }
  final EstadoExistencia estado;
  if (cantidad < m.minimo) {
    estado = EstadoExistencia.bajoMinimo;
  } else if (cad != null && !cad.isAfter(limiteCaducidad)) {
    estado = EstadoExistencia.caducaPronto;
  } else {
    estado = EstadoExistencia.ok;
  }
  return ExistenciaMaterial(material: m, cantidad: cantidad, estado: estado, caducidadProxima: cad, loteProximo: loteNum);
}

final alertasInventarioProvider = Provider<int>(
  (ref) => ref.watch(existenciasProvider).where((e) => e.estado != EstadoExistencia.ok).length,
);
