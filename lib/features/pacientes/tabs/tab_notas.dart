import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formato.dart';
import '../../../core/widgets/comunes.dart';
import '../../../data/models/catalogo.dart';
import '../../../data/models/expediente.dart';
import '../../../state/base_providers.dart';
import '../../../state/expediente_provider.dart';

class TabNotas extends ConsumerWidget {
  const TabNotas({super.key, required this.pacienteId});
  final String pacienteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notas = ref.watch(notasPacienteProvider(pacienteId));
    final cat = ref.watch(catalogoProvider);
    final puedeEditar = ref.watch(sesionProvider)?.puede(Permiso.expedienteEditar) ?? false;
    final principales = notas.where((n) => !n.esAdenda).toList();

    return Stack(
      children: [
        if (notas.isEmpty)
          const Vacio(icono: Icons.description_outlined, mensaje: 'Sin notas de evolución')
        else
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              for (final n in principales) ...[
                _TarjetaNota(nota: n, doctor: cat.doctor(n.doctorId)?.nombre ?? '', pacienteId: pacienteId, puedeEditar: puedeEditar),
                for (final a in notas.where((x) => x.notaPadreId == n.id).toList().reversed)
                  Padding(
                    padding: const EdgeInsets.only(left: 20, top: 6),
                    child: _TarjetaNota(nota: a, doctor: cat.doctor(a.doctorId)?.nombre ?? '', pacienteId: pacienteId, puedeEditar: puedeEditar),
                  ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        if (puedeEditar)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              heroTag: 'nueva-nota',
              onPressed: () => context.push('/paciente/$pacienteId/nota'),
              icon: const Icon(Icons.note_add_outlined),
              label: const Text('Nueva nota'),
            ),
          ),
      ],
    );
  }
}

class _TarjetaNota extends StatelessWidget {
  const _TarjetaNota({required this.nota, required this.doctor, required this.pacienteId, required this.puedeEditar});
  final NotaEvolucion nota;
  final String doctor;
  final String pacienteId;
  final bool puedeEditar;

  @override
  Widget build(BuildContext context) {
    Widget seccion(String letra, String texto) => texto.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 18, child: Text(letra, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColores.primario))),
              Expanded(child: Text(texto, style: const TextStyle(fontSize: 13.5))),
            ]),
          );

    return Tarjeta(
      onTap: !nota.firmada && puedeEditar ? () => context.push('/paciente/$pacienteId/nota?nota=${nota.id}') : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            if (nota.esAdenda) const Padding(padding: EdgeInsets.only(right: 6), child: Etiqueta('Adenda', color: AppColores.azul, fondo: AppColores.azulClaro)),
            Expanded(
              child: Text('${fechaCorta(nota.creadaEn)} · ${hora(nota.creadaEn)}', style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            nota.firmada
                ? const Etiqueta('Firmada', color: AppColores.exito, fondo: AppColores.exitoClaro, icono: Icons.lock_outline)
                : const Etiqueta('Borrador', color: AppColores.aviso, fondo: AppColores.avisoClaro),
          ]),
          Text(doctor, style: const TextStyle(fontSize: 12.5, color: AppColores.tenue)),
          seccion('S', nota.subjetivo),
          seccion('O', nota.objetivo),
          seccion('A', nota.analisis),
          seccion('P', nota.plan),
          if (nota.firmada && puedeEditar && !nota.esAdenda)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => context.push('/paciente/$pacienteId/nota?adenda=${nota.id}'),
                icon: const Icon(Icons.add_comment_outlined, size: 18),
                label: const Text('Agregar adenda'),
              ),
            ),
        ],
      ),
    );
  }
}
