import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formato.dart';
import '../../../core/widgets/comunes.dart';
import '../../../data/models/catalogo.dart';
import '../../../data/models/cobros.dart';
import '../../../state/base_providers.dart';
import '../../../state/cobros_provider.dart';

class TabPagos extends ConsumerWidget {
  const TabPagos({super.key, required this.pacienteId});
  final String pacienteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cuenta = ref.watch(cuentaPacienteProvider(pacienteId));
    final estado = ref.watch(cobrosProvider);
    final puedeCobrar = ref.watch(sesionProvider)?.puede(Permiso.cobroRegistrar) ?? false;

    // Estado de cuenta: cargos y pagos en orden cronológico inverso
    final movimientos = <({DateTime fecha, String concepto, double monto, bool esPago, String? detalle})>[
      for (final c in estado.cargos.where((c) => c.pacienteId == pacienteId && !c.cancelado))
        (fecha: c.fecha, concepto: c.concepto, monto: c.importe, esPago: false, detalle: null),
      for (final p in estado.pagos.where((p) => p.pacienteId == pacienteId))
        (
          fecha: p.fecha,
          concepto: 'Pago · recibo ${p.folio}',
          monto: p.monto,
          esPago: true,
          detalle: '${p.metodo.etiqueta}${p.referencia != null ? ' · ${p.referencia}' : ''}',
        ),
    ]..sort((a, b) => b.fecha.compareTo(a.fecha));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Tarjeta(
          child: Column(
            children: [
              FilaDato('Total de tratamientos', moneda(cuenta.cargos)),
              FilaDato('Total pagado', moneda(cuenta.pagos), colorValor: AppColores.exito),
              const Divider(height: 18),
              Row(children: [
                const Expanded(child: Text('Saldo', style: TextStyle(fontWeight: FontWeight.w700))),
                Text(moneda(cuenta.saldo),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: cuenta.saldo > 0 ? AppColores.acento : AppColores.exito)),
              ]),
              if (puedeCobrar) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => context.push('/paciente/$pacienteId/pago'),
                    icon: const Icon(Icons.payments_outlined),
                    label: const Text('Registrar pago'),
                  ),
                ),
              ],
            ],
          ),
        ),
        const TituloSeccion('Estado de cuenta'),
        if (movimientos.isEmpty) const Text('Sin movimientos', style: TextStyle(color: AppColores.tenue)),
        for (final m in movimientos)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: m.esPago ? AppColores.exitoClaro : AppColores.gris,
              child: Icon(m.esPago ? Icons.south_west : Icons.receipt_long_outlined,
                  color: m.esPago ? AppColores.exito : AppColores.tenue, size: 20),
            ),
            title: Text(m.concepto, style: const TextStyle(fontSize: 14)),
            subtitle: Text('${fechaCorta(m.fecha)}${m.detalle != null ? ' · ${m.detalle}' : ''}', style: const TextStyle(fontSize: 12)),
            trailing: Text(
              '${m.esPago ? '−' : ''}${moneda(m.monto)}',
              style: TextStyle(fontWeight: FontWeight.w600, color: m.esPago ? AppColores.exito : AppColores.texto),
            ),
          ),
      ],
    );
  }
}
