import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/ids.dart';
import '../data/models/cobros.dart';
import 'base_providers.dart';

class EstadoCobros {
  const EstadoCobros({required this.cargos, required this.pagos, this.comisiones = const []});
  final List<Cargo> cargos;
  final List<Pago> pagos;
  final List<Comision> comisiones;

  EstadoCobros copyWith({List<Cargo>? cargos, List<Pago>? pagos, List<Comision>? comisiones}) => EstadoCobros(
        cargos: cargos ?? this.cargos,
        pagos: pagos ?? this.pagos,
        comisiones: comisiones ?? this.comisiones,
      );
}

class ResumenCuenta {
  const ResumenCuenta({required this.cargos, required this.pagos});
  final double cargos;
  final double pagos;
  double get saldo => cargos - pagos;
}

/// Con la API: GET /pacientes/{id}/estado-cuenta, POST /pagos.
class CobrosNotifier extends Notifier<EstadoCobros> {
  @override
  EstadoCobros build() {
    final d = ref.read(datosDemoProvider);
    return EstadoCobros(cargos: d.cargos, pagos: d.pagos);
  }

  Cargo agregarCargo({
    required String pacienteId,
    required String concepto,
    required double importe,
    String? partidaId,
    String? doctorId,
  }) {
    final c = Cargo(
      id: nuevoId('cg'),
      pacienteId: pacienteId,
      concepto: concepto,
      importe: importe,
      fecha: DateTime.now(),
      partidaId: partidaId,
      doctorId: doctorId,
    );
    state = state.copyWith(cargos: [...state.cargos, c]);
    return c;
  }

  void agregarComision(Comision c) => state = state.copyWith(comisiones: [...state.comisiones, c]);

  Pago registrarPago({
    required String pacienteId,
    required double monto,
    required MetodoPago metodo,
    String? referencia,
  }) {
    if (monto <= 0) throw ArgumentError('El monto debe ser mayor a cero');
    final folio = state.pagos.fold<int>(0, (m, p) => p.folio > m ? p.folio : m) + 1;
    final p = Pago(
      id: nuevoId('pg'),
      folio: folio,
      pacienteId: pacienteId,
      monto: monto,
      metodo: metodo,
      fecha: DateTime.now(),
      referencia: referencia,
      recibidoPor: ref.read(sesionProvider)?.usuario.nombre,
    );
    state = state.copyWith(pagos: [...state.pagos, p]);
    return p;
  }
}

final cobrosProvider = NotifierProvider<CobrosNotifier, EstadoCobros>(CobrosNotifier.new);

final cuentaPacienteProvider = Provider.family<ResumenCuenta, String>((ref, pacienteId) {
  final e = ref.watch(cobrosProvider);
  final cargos = e.cargos.where((c) => c.pacienteId == pacienteId && !c.cancelado).fold<double>(0, (s, c) => s + c.importe);
  final pagos = e.pagos.where((p) => p.pacienteId == pacienteId).fold<double>(0, (s, p) => s + p.monto);
  return ResumenCuenta(cargos: cargos, pagos: pagos);
});

/// Ingresos (pagos) del día de hoy.
final ingresosHoyProvider = Provider<double>((ref) {
  final hoy = DateTime.now();
  return ref
      .watch(cobrosProvider)
      .pagos
      .where((p) => p.fecha.year == hoy.year && p.fecha.month == hoy.month && p.fecha.day == hoy.day)
      .fold<double>(0, (s, p) => s + p.monto);
});
