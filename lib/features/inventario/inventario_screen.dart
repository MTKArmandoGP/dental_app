import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/catalogo.dart';
import '../../data/models/inventario.dart';
import '../../state/base_providers.dart';
import '../../state/inventario_provider.dart';
import 'busqueda_codigo.dart';

class InventarioScreen extends ConsumerStatefulWidget {
  const InventarioScreen({super.key});

  @override
  ConsumerState<InventarioScreen> createState() => _InventarioScreenState();
}

class _InventarioScreenState extends ConsumerState<InventarioScreen> {
  String _q = '';
  final _buscador = TextEditingController();
  String? _categoria;
  EstadoExistencia? _soloEstado;

  @override
  void dispose() {
    _buscador.dispose();
    super.dispose();
  }

  /// Un lector USB/Bluetooth escribe el código y presiona Enter: si coincide exacto, se abre el material.
  Future<void> _alEnviarBusqueda(String v) async {
    final codigo = v.trim();
    if (codigo.isEmpty) return;
    final exacto = ref.read(inventarioProvider.notifier).porCodigo(codigo);
    final pareceCodigo = RegExp(r'^[0-9A-Za-z\-]{6,}$').hasMatch(codigo) && !codigo.contains(' ');
    if (exacto != null || pareceCodigo) {
      _buscador.clear();
      setState(() => _q = '');
      await resolverCodigo(context, ref, codigo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final existencias = ref.watch(existenciasProvider);
    final gestionar = ref.watch(sesionProvider)?.puede(Permiso.inventarioGestionar) ?? false;
    final sucursal = ref.watch(sesionProvider)?.sucursal ?? '';
    final categorias = existencias.map((e) => e.material.categoria).toSet().toList()..sort();
    final bajos = existencias.where((e) => e.estado == EstadoExistencia.bajoMinimo).length;
    final caducan = existencias.where((e) => e.estado == EstadoExistencia.caducaPronto).length;
    final q = _q.toLowerCase();
    final lista = existencias.where((e) {
      if (_categoria != null && e.material.categoria != _categoria) return false;
      if (_soloEstado != null && e.estado != _soloEstado) return false;
      if (q.isNotEmpty &&
          !e.material.nombre.toLowerCase().contains(q) &&
          !e.material.codigo.toLowerCase().contains(q) &&
          !(e.material.codigoBarras ?? '').contains(q)) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => a.estado == b.estado ? a.material.nombre.compareTo(b.material.nombre) : b.estado.index.compareTo(a.estado.index));

    Widget indicador(String titulo, int n, Color color, Color fondo, EstadoExistencia estado) => Expanded(
          child: Tarjeta(
            color: _soloEstado == estado ? fondo : Colors.white,
            colorBorde: _soloEstado == estado ? color : AppColores.borde,
            onTap: () => setState(() => _soloEstado = _soloEstado == estado ? null : estado),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
              Text('$n', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: color)),
            ]),
          ),
        );

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Inventario'),
          Text(sucursal, style: const TextStyle(fontSize: 13, color: AppColores.tenue, fontWeight: FontWeight.w400)),
        ]),
        actions: [
          IconButton(
            tooltip: 'Escanear código de barras',
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () => escanearYResolver(context, ref),
          ),
        ],
      ),
      floatingActionButton: gestionar
          ? FloatingActionButton.extended(
              heroTag: 'nuevo-material',
              onPressed: () async {
                final id = await context.push<String>('/material/nuevo');
                if (id != null && context.mounted) context.go('/inventario/$id');
              },
              icon: const Icon(Icons.add),
              label: const Text('Nuevo material'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          TextField(
            controller: _buscador,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Buscar, escanear o usar lector USB',
              suffixIcon: IconButton(
                tooltip: 'Escanear',
                icon: const Icon(Icons.qr_code_scanner, color: AppColores.primario),
                onPressed: () => escanearYResolver(context, ref),
              ),
            ),
            onChanged: (v) => setState(() => _q = v),
            onSubmitted: _alEnviarBusqueda,
          ),
          const SizedBox(height: 10),
          Row(children: [
            indicador('Bajo mínimo', bajos, AppColores.peligro, AppColores.peligroClaro, EstadoExistencia.bajoMinimo),
            const SizedBox(width: 10),
            indicador('Caducan en 30 días', caducan, AppColores.aviso, AppColores.avisoClaro, EstadoExistencia.caducaPronto),
          ]),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final c in [null, ...categorias])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(c ?? 'Todos'),
                      selected: _categoria == c,
                      showCheckmark: false,
                      labelStyle: TextStyle(color: _categoria == c ? Colors.white : AppColores.texto),
                      onSelected: (_) => setState(() => _categoria = c),
                    ),
                  ),
              ],
            ),
          ),
          const TituloSeccion('Materiales'),
          if (lista.isEmpty) const Vacio(icono: Icons.inventory_2_outlined, mensaje: 'Sin materiales con este filtro'),
          for (final e in lista)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _TarjetaMaterial(existencia: e),
            ),
        ],
      ),
    );
  }
}

class _TarjetaMaterial extends StatelessWidget {
  const _TarjetaMaterial({required this.existencia});
  final ExistenciaMaterial existencia;

  @override
  Widget build(BuildContext context) {
    final e = existencia;
    final m = e.material;
    final c = coloresExistencia(e.estado);
    return Tarjeta(
      onTap: () => context.go('/inventario/${m.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(m.nombre, style: const TextStyle(fontWeight: FontWeight.w600))),
            Etiqueta(c.texto, color: c.color, fondo: c.fondo),
          ]),
          const SizedBox(height: 2),
          Text(
            [
              m.codigo,
              m.unidad,
              if (e.loteProximo != null) 'Lote ${e.loteProximo}',
              if (e.caducidadProxima != null) 'Cad. ${fechaNumerica(e.caducidadProxima!).substring(3)}',
            ].join(' · '),
            style: const TextStyle(fontSize: 12, color: AppColores.tenue),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: BarraNivel(valor: e.nivel, color: c.color)),
            const SizedBox(width: 10),
            Text('${cantidad(e.cantidad)} / ${cantidad(m.maximo ?? m.minimo)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ]),
        ],
      ),
    );
  }
}
