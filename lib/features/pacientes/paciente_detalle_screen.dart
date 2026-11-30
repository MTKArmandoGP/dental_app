import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/acciones.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/catalogo.dart';
import '../../state/base_providers.dart';
import '../../state/pacientes_provider.dart';
import 'tabs/tab_archivos.dart';
import 'tabs/tab_notas.dart';
import 'tabs/tab_odontograma.dart';
import 'tabs/tab_pagos.dart';
import 'tabs/tab_plan.dart';
import 'tabs/tab_resumen.dart';

class PacienteDetalleScreen extends ConsumerWidget {
  const PacienteDetalleScreen({super.key, required this.pacienteId, this.pestanaInicial});
  final String pacienteId;

  /// resumen, odontograma, notas, plan, pagos, archivos
  final String? pestanaInicial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(pacienteProvider(pacienteId));
    final sesion = ref.watch(sesionProvider);
    if (p == null) {
      return Scaffold(appBar: AppBar(), body: const Vacio(icono: Icons.person_off_outlined, mensaje: 'Paciente no encontrado'));
    }
    final clinico = sesion?.puede(Permiso.expedienteVer) ?? false;

    // Recepción y contador no ven pestañas clínicas (igual que los permisos de la base).
    final pestanas = <(String clave, String titulo, Widget vista)>[
      ('resumen', 'Resumen', TabResumen(pacienteId: pacienteId)),
      if (clinico) ('odontograma', 'Odontograma', TabOdontograma(pacienteId: pacienteId)),
      if (clinico) ('notas', 'Notas', TabNotas(pacienteId: pacienteId)),
      ('plan', 'Plan', TabPlan(pacienteId: pacienteId)),
      ('pagos', 'Pagos', TabPagos(pacienteId: pacienteId)),
      if (clinico) ('archivos', 'Archivos', TabArchivos(pacienteId: pacienteId)),
    ];
    final inicial = pestanas.indexWhere((t) => t.$1 == pestanaInicial);

    return DefaultTabController(
      length: pestanas.length,
      initialIndex: inicial < 0 ? 0 : inicial,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Paciente', style: TextStyle(fontSize: 17)),
          actions: [
            if (p.telefonoNotificaciones != null)
              IconButton(
                tooltip: 'Llamar',
                icon: const Icon(Icons.call_outlined),
                onPressed: () => llamar(context, p.telefonoNotificaciones!),
              ),
            if (sesion?.puede(Permiso.pacienteGestionar) ?? false)
              IconButton(
                tooltip: 'Editar datos',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push('/paciente/${p.id}/editar'),
              ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Avatar(p.iniciales, tamano: 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.nombreCompleto, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                        Text(
                          [
                            if (p.edad != null) '${p.edad} años',
                            'Exp. ${p.expediente}',
                            telefono(p.telefonoNotificaciones),
                          ].join(' · '),
                          style: const TextStyle(color: AppColores.tenue, fontSize: 13),
                        ),
                        if (p.esMenor && p.responsableNombre != null)
                          Text('Responsable: ${p.responsableNombre} (${p.responsableParentesco ?? ''})',
                              style: const TextStyle(color: AppColores.tenue, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (p.alertas.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: BannerAlerta('Alerta médica: ${p.alertas.map((a) => a.texto).join(' · ')}'),
              ),
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: AppColores.primario,
              unselectedLabelColor: AppColores.tenue,
              indicatorColor: AppColores.primario,
              tabs: [for (final t in pestanas) Tab(text: t.$2)],
            ),
            const Divider(),
            Expanded(child: TabBarView(children: [for (final t in pestanas) t.$3])),
          ],
        ),
      ),
    );
  }
}
