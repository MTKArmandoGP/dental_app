class Cargo {
  const Cargo({
    required this.id,
    required this.pacienteId,
    required this.concepto,
    required this.importe,
    required this.fecha,
    this.partidaId,
    this.doctorId,
    this.cancelado = false,
  });

  final String id;
  final String pacienteId;
  final String concepto;
  final double importe;
  final DateTime fecha;
  final String? partidaId;
  final String? doctorId;
  final bool cancelado;
}

enum MetodoPago { efectivo, tarjetaDebito, tarjetaCredito, transferencia }

extension MetodoPagoX on MetodoPago {
  String get etiqueta => switch (this) {
        MetodoPago.efectivo => 'Efectivo',
        MetodoPago.tarjetaDebito => 'Débito',
        MetodoPago.tarjetaCredito => 'Crédito',
        MetodoPago.transferencia => 'Transferencia',
      };
}

class Pago {
  const Pago({
    required this.id,
    required this.folio,
    required this.pacienteId,
    required this.monto,
    required this.metodo,
    required this.fecha,
    this.referencia,
    this.recibidoPor,
  });

  final String id;
  final int folio;
  final String pacienteId;
  final double monto;
  final MetodoPago metodo;
  final DateTime fecha;
  final String? referencia;
  final String? recibidoPor;
}

class Comision {
  const Comision({required this.doctorId, required this.cargoId, required this.base, required this.monto});
  final String doctorId;
  final String cargoId;
  final double base;
  final double monto;
}
