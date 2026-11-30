import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/catalogo.dart';
import '../../data/models/inventario.dart';
import '../../state/base_providers.dart';
import '../../state/inventario_provider.dart';

class MaterialDetalleScreen extends ConsumerWidget {
  const MaterialDetalleScreen({super.key, required this.materialId});
  final String materialId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inv = ref.watch(inventarioProvider);
    final existencias = ref.watch(existenciasProvider);
    final sesion = ref.watch(sesionProvider);
    final e = existencias.where((x) => x.material.id == materialId).firstOrNull;
    if (e == null) return Scaffold(appBar: AppBar(), body: const Vacio(icono: Icons.inventory_2_outlined, mensaje: 'Material no encontrado'));
    final m = e.material;
    final c = coloresExistencia(e.estado);
    final lotes = inv.lotesDe(m.id)
      ..sort((a, b) => (a.caducidad ?? DateTime(9999)).compareTo(b.caducidad ?? DateTime(9999)));
    final movimientos = inv.movimientos.where((x) => x.materialId == m.id).toList()..sort((a, b) => b.fecha.compareTo(a.fecha));
    final gestionar = sesion?.puede(Permiso.inventarioGestionar) ?? false;
    final consumir = sesion?.puede(Permiso.inventarioConsumo) ?? false;

    Lote? loteDe(String? id) => inv.lotes.where((l) => l.id == id).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(m.codigo),
        actions: [
          if (gestionar)
            IconButton(
              tooltip: 'Editar material',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/material/${m.id}/editar'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Text(m.nombre, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          Text('${m.categoria} · ${m.unidad}${m.proveedor != null ? ' · ${m.proveedor}' : ''}',
              style: const TextStyle(color: AppColores.tenue)),
          const SizedBox(height: 12),
          Tarjeta(
            child: Column(children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Existencia', style: TextStyle(fontSize: 12, color: AppColores.tenue)),
                    Text('${cantidad(e.cantidad)} ${m.unidad}${e.cantidad == 1 ? '' : 's'}',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: c.color)),
                  ]),
                ),
                Etiqueta(c.texto, color: c.color, fondo: c.fondo),
              ]),
              const SizedBox(height: 10),
              BarraNivel(valor: e.nivel, color: c.color),
              const SizedBox(height: 8),
              FilaDato('Mínimo', cantidad(m.minimo)),
              if (m.maximo != null) FilaDato('Máximo', cantidad(m.maximo!)),
              FilaDato('Costo unitario', moneda(m.costo)),
              FilaDato('Código de barras', m.codigoBarras ?? 'Sin registrar'),
              if (m.maximo != null && e.cantidad < m.maximo!)
                FilaDato('Sugerido para pedir', '${cantidad(m.maximo! - e.cantidad)} ${m.unidad}s', negrita: true),
            ]),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (gestionar)
              FilledButton.icon(
                onPressed: () => _movimiento(context, ref, m, TipoMovimiento.entrada, lotes),
                icon: const Icon(Icons.add),
                label: const Text('Entrada'),
              ),
            if (consumir)
              OutlinedButton.icon(
                onPressed: () => _movimiento(context, ref, m, TipoMovimiento.consumo, lotes),
                icon: const Icon(Icons.remove),
                label: const Text('Consumo'),
              ),
            if (gestionar)
              OutlinedButton.icon(
                onPressed: () => _movimiento(context, ref, m, TipoMovimiento.merma, lotes),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Merma'),
              ),
            if (gestionar)
              OutlinedButton.icon(
                onPressed: () => _movimiento(context, ref, m, TipoMovimiento.ajuste, lotes),
                icon: const Icon(Icons.tune),
                label: const Text('Ajuste'),
              ),
          ]),
          if (m.controlaLote) ...[
            const TituloSeccion('Lotes'),
            if (lotes.isEmpty) const Text('Sin lotes', style: TextStyle(color: AppColores.tenue)),
            for (final l in lotes)
              Builder(builder: (context) {
                final n = inv.existencia(m.id, loteId: l.id);
                final caducado = l.caducidad != null && l.caducidad!.isBefore(soloFecha(DateTime.now()));
                final pronto = l.caducidad != null && l.caducidad!.difference(DateTime.now()).inDays <= 30;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.qr_code_2, color: caducado ? AppColores.peligro : (pronto ? AppColores.aviso : AppColores.tenue)),
                  title: Text('Lote ${l.numero}'),
                  subtitle: Text(l.caducidad == null
                      ? 'Sin caducidad'
                      : '${caducado ? 'Caducó' : 'Caduca'} el ${fechaCorta(l.caducidad!)}'),
                  trailing: Text(cantidad(n), style: TextStyle(fontWeight: FontWeight.w700, color: n <= 0 ? AppColores.tenue : AppColores.texto)),
                );
              }),
          ],
          const TituloSeccion('Movimientos (kárdex)'),
          for (final mv in movimientos.take(30))
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: CircleAvatar(
                radius: 16,
                backgroundColor: mv.cantidad > 0 ? AppColores.exitoClaro : AppColores.peligroClaro,
                child: Icon(mv.cantidad > 0 ? Icons.south_west : Icons.north_east,
                    size: 16, color: mv.cantidad > 0 ? AppColores.exito : AppColores.peligro),
              ),
              title: Text('${mv.tipo.etiqueta}${loteDe(mv.loteId) != null ? ' · lote ${loteDe(mv.loteId)!.numero}' : ''}'),
              subtitle: Text('${fechaCorta(mv.fecha)}${mv.referencia != null ? ' · ${mv.referencia}' : ''}${mv.notas != null ? ' · ${mv.notas}' : ''}'),
              trailing: Text(
                '${mv.cantidad > 0 ? '+' : ''}${cantidad(mv.cantidad)}',
                style: TextStyle(fontWeight: FontWeight.w700, color: mv.cantidad > 0 ? AppColores.exito : AppColores.peligro),
              ),
            ),
        ],
      ),
    );
  }

  void _movimiento(BuildContext context, WidgetRef ref, MaterialDental m, TipoMovimiento tipo, List<Lote> lotes) =>
      registrarMovimiento(context, m, tipo);
}

/// Hoja para registrar entrada, consumo, merma o ajuste de un material.
Future<void> registrarMovimiento(BuildContext context, MaterialDental m, TipoMovimiento tipo) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) => HojaMovimiento(material: m, tipo: tipo),
  );
  if (r == true && context.mounted) mostrarMensaje(context, '${tipo.etiqueta} registrada · ${m.nombre}');
}

class HojaMovimiento extends ConsumerStatefulWidget {
  const HojaMovimiento({super.key, required this.material, required this.tipo});
  final MaterialDental material;
  final TipoMovimiento tipo;

  @override
  ConsumerState<HojaMovimiento> createState() => _HojaMovimientoState();
}

class _HojaMovimientoState extends ConsumerState<HojaMovimiento> {
  late final List<Lote> _lotes = ref.read(inventarioProvider).lotesDe(widget.material.id)
    ..sort((a, b) => (a.caducidad ?? DateTime(9999)).compareTo(b.caducidad ?? DateTime(9999)));
  final _cantidad = TextEditingController();
  final _nuevoLote = TextEditingController();
  final _notas = TextEditingController();
  String? _loteId;
  DateTime? _caducidad;
  bool _restar = false;

  @override
  void initState() {
    super.initState();
    // Por defecto, el lote con existencia que caduca primero (FEFO)
    final inv = ref.read(inventarioProvider);
    final conExistencia = _lotes.where((l) => inv.existencia(widget.material.id, loteId: l.id) > 0).toList();
    if (widget.tipo != TipoMovimiento.entrada && _lotes.isNotEmpty) {
      _loteId = (conExistencia.isNotEmpty ? conExistencia.first : _lotes.first).id;
    }
  }

  @override
  void dispose() {
    _cantidad.dispose();
    _nuevoLote.dispose();
    _notas.dispose();
    super.dispose();
  }

  void _guardar() {
    final n = double.tryParse(_cantidad.text) ?? 0;
    if (n <= 0) {
      mostrarMensaje(context, 'Escribe una cantidad mayor a cero', error: true);
      return;
    }
    final entradaConLoteNuevo = widget.tipo == TipoMovimiento.entrada && _nuevoLote.text.trim().isNotEmpty;
    ref.read(inventarioProvider.notifier).registrar(
          materialId: widget.material.id,
          tipo: widget.tipo,
          cantidad: widget.tipo == TipoMovimiento.ajuste && _restar ? -n : n,
          loteId: entradaConLoteNuevo ? null : _loteId,
          nuevoLoteNumero: entradaConLoteNuevo ? _nuevoLote.text : null,
          nuevoLoteCaducidad: entradaConLoteNuevo ? _caducidad : null,
          notas: _notas.text.trim().isEmpty ? null : _notas.text.trim(),
        );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.material;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${widget.tipo.etiqueta} · ${m.nombre}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          if (widget.tipo == TipoMovimiento.ajuste) ...[
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Sumar')),
                ButtonSegment(value: true, label: Text('Restar')),
              ],
              selected: {_restar},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _restar = v.first),
            ),
            const SizedBox(height: 10),
          ],
          TextField(
            controller: _cantidad,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            decoration: InputDecoration(labelText: 'Cantidad (${m.unidad}s)'),
          ),
          if (m.controlaLote) ...[
            const SizedBox(height: 12),
            if (_lotes.isNotEmpty) ...[
              const Text('Lote', style: TextStyle(fontSize: 12.5, color: AppColores.tenue)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final l in _lotes)
                  ChoiceChip(
                    label: Text(l.numero),
                    selected: _loteId == l.id && _nuevoLote.text.isEmpty,
                    showCheckmark: false,
                    labelStyle: TextStyle(color: _loteId == l.id && _nuevoLote.text.isEmpty ? Colors.white : AppColores.texto),
                    onSelected: (_) => setState(() {
                      _loteId = l.id;
                      _nuevoLote.clear();
                    }),
                  ),
              ]),
            ],
            if (widget.tipo == TipoMovimiento.entrada) ...[
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _nuevoLote,
                    decoration: const InputDecoration(labelText: 'Lote nuevo'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CampoSelector(
                    etiqueta: 'Caducidad',
                    valor: _caducidad == null ? null : fechaNumerica(_caducidad!),
                    onTap: () async {
                      final f = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now().add(const Duration(days: 365)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 3650)),
                      );
                      if (f != null) setState(() => _caducidad = f);
                    },
                  ),
                ),
              ]),
            ],
          ],
          const SizedBox(height: 10),
          TextField(controller: _notas, decoration: const InputDecoration(labelText: 'Notas (opcional)')),
          const SizedBox(height: 16),
          FilledButton(onPressed: _guardar, child: Text('Registrar ${widget.tipo.etiqueta.toLowerCase()}')),
        ],
      ),
    );
  }
}
