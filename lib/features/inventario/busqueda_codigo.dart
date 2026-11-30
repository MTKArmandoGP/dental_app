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
import 'escaner_screen.dart';
import 'material_detalle_screen.dart';

/// Escanea con la cámara y resuelve el código.
Future<void> escanearYResolver(BuildContext context, WidgetRef ref) async {
  final codigo = await escanearCodigo(context, titulo: 'Escanear material');
  if (codigo == null || !context.mounted) return;
  await resolverCodigo(context, ref, codigo);
}

/// Si el código existe muestra acciones rápidas; si no, ofrece dar de alta el material.
/// También lo usa el buscador cuando un lector USB/Bluetooth "teclea" el código y presiona Enter.
Future<void> resolverCodigo(BuildContext context, WidgetRef ref, String codigo) async {
  final m = ref.read(inventarioProvider.notifier).porCodigo(codigo);
  final sesion = ref.read(sesionProvider);
  final gestionar = sesion?.puede(Permiso.inventarioGestionar) ?? false;

  if (m == null) {
    if (!gestionar) {
      mostrarMensaje(context, 'No hay ningún material con el código $codigo', error: true);
      return;
    }
    final alta = await confirmar(
      context,
      titulo: 'Material no registrado',
      mensaje: 'No hay ningún material con el código $codigo.\n\n¿Quieres darlo de alta ahora?',
      aceptar: 'Dar de alta',
    );
    if (alta && context.mounted) {
      final id = await context.push<String>('/material/nuevo?codigo=${Uri.encodeQueryComponent(codigo)}');
      if (id != null && context.mounted) context.go('/inventario/$id');
    }
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (hoja) => _AccionesRapidas(material: m, contextoPadre: context),
  );
}

class _AccionesRapidas extends ConsumerWidget {
  const _AccionesRapidas({required this.material, required this.contextoPadre});
  final MaterialDental material;
  final BuildContext contextoPadre;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(existenciasProvider).where((x) => x.material.id == material.id).firstOrNull;
    final sesion = ref.watch(sesionProvider);
    final gestionar = sesion?.puede(Permiso.inventarioGestionar) ?? false;
    final consumir = sesion?.puede(Permiso.inventarioConsumo) ?? false;
    final c = e == null ? null : coloresExistencia(e.estado);

    void abrir(TipoMovimiento tipo) {
      Navigator.pop(context);
      registrarMovimiento(contextoPadre, material, tipo);
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              const Icon(Icons.check_circle, color: AppColores.exito),
              const SizedBox(width: 8),
              Expanded(child: Text(material.nombre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 4),
            Text('${material.codigo} · ${material.codigoBarras ?? ''}', style: const TextStyle(color: AppColores.tenue, fontSize: 13)),
            if (e != null && c != null) ...[
              const SizedBox(height: 12),
              Row(children: [
                Text('Existencia: ${cantidad(e.cantidad)} ${material.unidad}s', style: const TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                Etiqueta(c.texto, color: c.color, fondo: c.fondo),
              ]),
            ],
            const SizedBox(height: 16),
            Row(children: [
              if (gestionar)
                Expanded(
                  child: FilledButton.icon(onPressed: () => abrir(TipoMovimiento.entrada), icon: const Icon(Icons.add), label: const Text('Entrada')),
                ),
              if (gestionar && consumir) const SizedBox(width: 10),
              if (consumir)
                Expanded(
                  child: OutlinedButton.icon(onPressed: () => abrir(TipoMovimiento.consumo), icon: const Icon(Icons.remove), label: const Text('Consumo')),
                ),
            ]),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                contextoPadre.go('/inventario/${material.id}');
              },
              child: const Text('Ver detalle, lotes y movimientos'),
            ),
          ],
        ),
      ),
    );
  }
}
