import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formato.dart';
import '../../../core/utils/ids.dart';
import '../../../core/widgets/comunes.dart';
import '../../../data/models/expediente.dart';
import '../../../state/expediente_provider.dart';

/// Radiografías y fotografías clínicas. En la v1 se toman con la cámara del teléfono;
/// con la API se suben al almacenamiento cifrado (POST /archivos con URL firmada).
class TabArchivos extends ConsumerWidget {
  const TabArchivos({super.key, required this.pacienteId});
  final String pacienteId;

  Future<void> _agregar(BuildContext context, WidgetRef ref, ImageSource origen) async {
    final tipo = await mostrarSelector<TipoArchivo>(
      context,
      titulo: 'Tipo de archivo',
      opciones: TipoArchivo.values,
      etiqueta: (t) => t.etiqueta,
      conBusqueda: false,
    );
    if (tipo == null || !context.mounted) return;
    try {
      final foto = await ImagePicker().pickImage(source: origen, imageQuality: 85, maxWidth: 2400);
      if (foto == null || !context.mounted) return;
      ref.read(archivosProvider.notifier).agregar(ArchivoClinico(
            id: nuevoId('ar'),
            pacienteId: pacienteId,
            tipo: tipo,
            fecha: DateTime.now(),
            rutaLocal: foto.path,
          ));
      if (context.mounted) mostrarMensaje(context, '${tipo.etiqueta} agregada al expediente');
    } catch (_) {
      if (context.mounted) mostrarMensaje(context, 'No se pudo acceder a la cámara o galería', error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final archivos = ref.watch(archivosPacienteProvider(pacienteId));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _agregar(context, ref, ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Tomar foto'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _agregar(context, ref, ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Galería'),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        if (archivos.isEmpty)
          const Vacio(icono: Icons.image_outlined, mensaje: 'Sin radiografías ni fotografías')
        else
          GridView.count(
            crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.85,
            children: [
              for (final a in archivos)
                Tarjeta(
                  padding: EdgeInsets.zero,
                  onTap: a.rutaLocal == null ? null : () => _ver(context, a),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                          child: a.rutaLocal != null
                              ? Image.file(File(a.rutaLocal!), fit: BoxFit.cover)
                              : Container(color: AppColores.gris, child: const Icon(Icons.image_outlined, color: AppColores.tenue)),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.tipo.etiqueta, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                            Text(fechaCorta(a.fecha), style: const TextStyle(fontSize: 11.5, color: AppColores.tenue)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }

  void _ver(BuildContext context, ArchivoClinico a) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(a.tipo.etiqueta, style: const TextStyle(color: Colors.white)),
        ),
        body: Center(
          child: InteractiveViewer(maxScale: 6, child: Image.file(File(a.rutaLocal!))),
        ),
      ),
    ));
  }
}
