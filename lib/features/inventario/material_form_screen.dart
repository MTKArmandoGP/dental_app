import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/inventario.dart';
import '../../state/inventario_provider.dart';
import 'escaner_screen.dart';

const _categoriasBase = ['Anestésicos', 'Restauración', 'Endodoncia', 'Desechables', 'Instrumental', 'Medicamentos', 'Ortodoncia', 'Prótesis'];
const _unidades = ['pieza', 'caja', 'cartucho', 'jeringa', 'frasco', 'kit', 'bolsa', 'litro', 'paquete', 'rollo'];

/// Alta y edición de materiales. Para alta puede recibir el código de barras ya escaneado.
class MaterialFormScreen extends ConsumerStatefulWidget {
  const MaterialFormScreen({super.key, this.materialId, this.codigoBarras});
  final String? materialId;
  final String? codigoBarras;

  @override
  ConsumerState<MaterialFormScreen> createState() => _MaterialFormScreenState();
}

class _MaterialFormScreenState extends ConsumerState<MaterialFormScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _codigo = TextEditingController();
  final _barras = TextEditingController();
  final _minimo = TextEditingController(text: '1');
  final _maximo = TextEditingController();
  final _costo = TextEditingController();
  final _proveedor = TextEditingController();
  final _existencia = TextEditingController();
  final _lote = TextEditingController();
  String _categoria = _categoriasBase.first;
  String _unidad = _unidades.first;
  bool _controlaLote = true;
  DateTime? _caducidad;
  MaterialDental? _original;

  bool get _editando => _original != null;

  @override
  void initState() {
    super.initState();
    final m = widget.materialId == null ? null : ref.read(inventarioProvider.notifier).porId(widget.materialId!);
    if (m != null) {
      _original = m;
      _nombre.text = m.nombre;
      _codigo.text = m.codigo;
      _barras.text = m.codigoBarras ?? '';
      _minimo.text = cantidad(m.minimo);
      _maximo.text = m.maximo == null ? '' : cantidad(m.maximo!);
      _costo.text = m.costo == 0 ? '' : m.costo.toStringAsFixed(2);
      _proveedor.text = m.proveedor ?? '';
      _categoria = m.categoria;
      _unidad = m.unidad;
      _controlaLote = m.controlaLote;
    } else {
      _barras.text = widget.codigoBarras ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [_nombre, _codigo, _barras, _minimo, _maximo, _costo, _proveedor, _existencia, _lote]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Propone un código interno a partir de la categoría (ANE-002, RES-003…).
  void _sugerirCodigo() {
    if (_codigo.text.trim().isNotEmpty) return;
    final prefijo = _categoria
        .toUpperCase()
        .replaceAll(RegExp('[ÁÀ]'), 'A')
        .replaceAll(RegExp('[ÉÈ]'), 'E')
        .replaceAll(RegExp('[ÍÌ]'), 'I')
        .replaceAll(RegExp('[ÓÒ]'), 'O')
        .replaceAll(RegExp('[ÚÙ]'), 'U')
        .replaceAll(RegExp('[^A-Z]'), '');
    final p = prefijo.length >= 3 ? prefijo.substring(0, 3) : prefijo.padRight(3, 'X');
    final n = ref.read(inventarioProvider).materiales.where((m) => m.codigo.startsWith('$p-')).length + 1;
    _codigo.text = '$p-${n.toString().padLeft(3, '0')}';
  }

  Future<void> _escanear() async {
    final c = await escanearCodigo(context, titulo: 'Código del material');
    if (c == null || !mounted) return;
    final existente = ref.read(inventarioProvider.notifier).porCodigo(c);
    if (existente != null && existente.id != _original?.id) {
      mostrarMensaje(context, 'Ese código ya pertenece a "${existente.nombre}"', error: true);
      return;
    }
    setState(() => _barras.text = c);
  }

  double? _num(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', ''));

  void _guardar() {
    _sugerirCodigo();
    if (!(_form.currentState?.validate() ?? false)) return;
    final notifier = ref.read(inventarioProvider.notifier);
    final datos = MaterialDental(
      id: _original?.id ?? '',
      codigo: _codigo.text.trim().toUpperCase(),
      nombre: _nombre.text.trim(),
      categoria: _categoria,
      unidad: _unidad,
      minimo: _num(_minimo) ?? 0,
      maximo: _num(_maximo),
      costo: _num(_costo) ?? 0,
      controlaLote: _controlaLote,
      proveedor: _proveedor.text.trim().isEmpty ? null : _proveedor.text.trim(),
      codigoBarras: _barras.text.trim().isEmpty ? null : _barras.text.trim(),
    );
    try {
      if (_editando) {
        notifier.actualizarMaterial(datos);
        mostrarMensaje(context, 'Material actualizado');
        context.pop();
      } else {
        final nuevo = notifier.crearMaterial(
          datos,
          existenciaInicial: _num(_existencia) ?? 0,
          lote: _lote.text.trim().isEmpty ? null : _lote.text.trim(),
          caducidad: _caducidad,
        );
        mostrarMensaje(context, '${nuevo.nombre} dado de alta (${nuevo.codigo})');
        context.pop(nuevo.id);
      }
    } on ArgumentError catch (e) {
      mostrarMensaje(context, '${e.message}', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categorias = {..._categoriasBase, ...ref.watch(inventarioProvider).materiales.map((m) => m.categoria)}.toList();
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    String? requeridoNumero(String? v) => double.tryParse((v ?? '').trim()) == null ? 'Número' : null;

    Widget chips(List<String> opciones, String actual, ValueChanged<String> alElegir) => Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final o in opciones)
              ChoiceChip(
                label: Text(o),
                selected: actual == o,
                showCheckmark: false,
                labelStyle: TextStyle(color: actual == o ? Colors.white : AppColores.texto),
                onSelected: (_) => alElegir(o),
              ),
          ],
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar material' : 'Nuevo material'),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => context.pop()),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          children: [
            TextFormField(
              controller: _barras,
              decoration: InputDecoration(
                labelText: 'Código de barras',
                helperText: 'Escanéalo con la cámara o con un lector USB/Bluetooth',
                prefixIcon: const Icon(Icons.qr_code_2),
                suffixIcon: IconButton(tooltip: 'Escanear', icon: const Icon(Icons.qr_code_scanner), onPressed: _escanear),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nombre,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nombre *', hintText: 'Ej. Resina compuesta A3 (jeringa 4 g)'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
            ),
            const TituloSeccion('Categoría'),
            chips(categorias, _categoria, (c) => setState(() => _categoria = c)),
            const TituloSeccion('Unidad'),
            chips(_unidades, _unidad, (u) => setState(() => _unidad = u)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _codigo,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Código interno', hintText: 'Automático'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _costo,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: decimal,
                  decoration: const InputDecoration(labelText: 'Costo unitario', prefixText: r'$ '),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _minimo,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: decimal,
                  decoration: const InputDecoration(labelText: 'Mínimo *'),
                  validator: requeridoNumero,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _maximo,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: decimal,
                  decoration: const InputDecoration(labelText: 'Máximo'),
                  validator: (v) {
                    final max = double.tryParse((v ?? '').trim());
                    final min = _num(_minimo);
                    if (max != null && min != null && max < min) return 'Menor al mínimo';
                    return null;
                  },
                ),
              ),
            ]),
            const SizedBox(height: 12),
            TextFormField(controller: _proveedor, decoration: const InputDecoration(labelText: 'Proveedor habitual')),
            const SizedBox(height: 8),
            Tarjeta(
              padding: EdgeInsets.zero,
              child: SwitchListTile(
                value: _controlaLote,
                onChanged: (v) => setState(() => _controlaLote = v),
                title: const Text('Controlar lote y caducidad', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Recomendado para anestésicos, resinas y medicamentos', style: TextStyle(fontSize: 12)),
              ),
            ),
            if (!_editando) ...[
              const TituloSeccion('Existencia inicial (opcional)'),
              TextFormField(
                controller: _existencia,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: decimal,
                decoration: InputDecoration(labelText: 'Cantidad en ${_unidad}s'),
                onChanged: (_) => setState(() {}),
              ),
              if (_controlaLote && (_num(_existencia) ?? 0) > 0) ...[
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: TextFormField(controller: _lote, decoration: const InputDecoration(labelText: 'Lote'))),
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
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(onPressed: _guardar, child: Text(_editando ? 'Guardar cambios' : 'Dar de alta')),
        ),
      ),
    );
  }
}
