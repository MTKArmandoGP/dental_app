import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/comunes.dart';
import '../../../data/models/catalogo.dart';
import '../../../data/models/expediente.dart';
import '../../../state/base_providers.dart';
import '../../../state/expediente_provider.dart';
import '../../expediente/odontograma_widget.dart';

class TabOdontograma extends ConsumerStatefulWidget {
  const TabOdontograma({super.key, required this.pacienteId});
  final String pacienteId;

  @override
  ConsumerState<TabOdontograma> createState() => _TabOdontogramaState();
}

class _TabOdontogramaState extends ConsumerState<TabOdontograma> {
  int? _pieza;

  @override
  Widget build(BuildContext context) {
    final registros = ref.watch(odontogramaPacienteProvider(widget.pacienteId));
    final puedeEditar = ref.watch(sesionProvider)?.puede(Permiso.expedienteEditar) ?? false;
    final dePieza = _pieza == null ? const <RegistroDental>[] : registros.where((r) => r.pieza == _pieza).toList();
    final planificados = registros.where((r) => r.estado == EstadoHallazgo.planificado).length;
    final caries = registros.where((r) => r.hallazgo == Hallazgo.caries).map((r) => r.pieza).toSet().length;
    final ausentes = registros.where((r) => r.hallazgo == Hallazgo.ausente).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
      children: [
        Tarjeta(
          padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
          child: Odontograma(
            registros: registros,
            seleccionada: _pieza,
            onTap: (pieza, _) => setState(() => _pieza = _pieza == pieza ? null : pieza),
          ),
        ),
        const SizedBox(height: 10),
        const LeyendaOdontograma(),
        const SizedBox(height: 12),
        if (_pieza != null)
          Tarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pieza $_pieza · ${Fdi.nombre(_pieza!)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                if (dePieza.isEmpty)
                  const Text('Sin hallazgos registrados (sana)', style: TextStyle(color: AppColores.tenue))
                else
                  for (final r in dePieza)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(children: [
                        Container(width: 10, height: 10, color: Color(r.hallazgo.color)),
                        const SizedBox(width: 8),
                        Expanded(child: Text('${r.hallazgo.etiqueta} · ${r.superficie.nombre}')),
                        Text(r.estado.name, style: const TextStyle(fontSize: 12, color: AppColores.tenue)),
                      ]),
                    ),
              ],
            ),
          )
        else
          Row(
            children: [
              Expanded(child: _Indicador('Piezas con caries', '$caries', AppColores.peligro)),
              const SizedBox(width: 8),
              Expanded(child: _Indicador('Planificados', '$planificados', AppColores.aviso)),
              const SizedBox(width: 8),
              Expanded(child: _Indicador('Ausentes', '$ausentes', AppColores.texto)),
            ],
          ),
        const SizedBox(height: 14),
        if (puedeEditar)
          FilledButton.icon(
            onPressed: () => context.push('/paciente/${widget.pacienteId}/odontograma'),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar odontograma'),
          ),
      ],
    );
  }
}

class _Indicador extends StatelessWidget {
  const _Indicador(this.titulo, this.valor, this.color);
  final String titulo;
  final String valor;
  final Color color;

  @override
  Widget build(BuildContext context) => Tarjeta(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: const TextStyle(fontSize: 11.5, color: AppColores.tenue)),
            Text(valor, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
      );
}
