class MaterialDental {
  const MaterialDental({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.categoria,
    required this.unidad,
    required this.minimo,
    this.maximo,
    this.costo = 0,
    this.controlaLote = true,
    this.proveedor,
    this.codigoBarras,
  });

  final String id;
  final String codigo;
  final String nombre;
  final String categoria;
  final String unidad;
  final double minimo;
  final double? maximo;
  final double costo;
  final bool controlaLote;
  final String? proveedor;

  /// EAN-13, UPC o Code 128 impreso en el empaque (se lee con la cámara o un lector USB).
  final String? codigoBarras;

  MaterialDental copyWith({
    String? codigo,
    String? nombre,
    String? categoria,
    String? unidad,
    double? minimo,
    double? maximo,
    double? costo,
    bool? controlaLote,
    String? proveedor,
    String? codigoBarras,
  }) =>
      MaterialDental(
        id: id,
        codigo: codigo ?? this.codigo,
        nombre: nombre ?? this.nombre,
        categoria: categoria ?? this.categoria,
        unidad: unidad ?? this.unidad,
        minimo: minimo ?? this.minimo,
        maximo: maximo ?? this.maximo,
        costo: costo ?? this.costo,
        controlaLote: controlaLote ?? this.controlaLote,
        proveedor: proveedor ?? this.proveedor,
        codigoBarras: codigoBarras ?? this.codigoBarras,
      );
}

class Lote {
  const Lote({required this.id, required this.materialId, required this.numero, this.caducidad});
  final String id;
  final String materialId;
  final String numero;
  final DateTime? caducidad;
}

enum TipoMovimiento { entrada, consumo, ajuste, merma }

extension TipoMovimientoX on TipoMovimiento {
  String get etiqueta => switch (this) {
        TipoMovimiento.entrada => 'Entrada',
        TipoMovimiento.consumo => 'Consumo',
        TipoMovimiento.ajuste => 'Ajuste',
        TipoMovimiento.merma => 'Merma',
      };
}

class MovimientoInventario {
  const MovimientoInventario({
    required this.id,
    required this.materialId,
    required this.tipo,
    required this.cantidad,
    required this.fecha,
    this.loteId,
    this.referencia,
    this.notas,
  });

  final String id;
  final String materialId;
  final String? loteId;
  final TipoMovimiento tipo;

  /// Positiva entra, negativa sale.
  final double cantidad;
  final DateTime fecha;
  final String? referencia;
  final String? notas;
}

enum EstadoExistencia { ok, bajoMinimo, caducaPronto }

class ExistenciaMaterial {
  const ExistenciaMaterial({
    required this.material,
    required this.cantidad,
    required this.estado,
    this.caducidadProxima,
    this.loteProximo,
  });

  final MaterialDental material;
  final double cantidad;
  final EstadoExistencia estado;
  final DateTime? caducidadProxima;
  final String? loteProximo;

  double get nivel {
    final ref = material.maximo ?? (material.minimo * 2);
    if (ref <= 0) return 1;
    return (cantidad / ref).clamp(0, 1).toDouble();
  }
}
