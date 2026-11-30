import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/logo.dart';
import '../../data/models/catalogo.dart';
import '../../state/base_providers.dart';
import '../../state/inventario_provider.dart';
import '../../state/mensajes_provider.dart';

/// Barra inferior: Agenda · Pacientes · [+ Nueva cita] · Inventario · Más.
/// En tabletas horizontales se usa un riel lateral.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  int get _indiceVisual => shell.currentIndex < 2 ? shell.currentIndex : shell.currentIndex + 1;

  void _seleccionar(BuildContext context, int i, bool puedeAgendar) {
    if (i == 2) {
      if (puedeAgendar) context.push('/cita/nueva');
      return;
    }
    final rama = i < 2 ? i : i - 1;
    shell.goBranch(rama, initialLocation: rama == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int alertasInv = ref.watch(alertasInventarioProvider);
    final int pendientes = ref.watch(notificacionesPendientesProvider) + ref.watch(mensajesNoLeidosProvider);
    final puedeAgendar = ref.watch(sesionProvider)?.puede(Permiso.agendaGestionar) ?? false;
    final ancho = MediaQuery.sizeOf(context).width;

    Widget conInsignia(IconData icono, int n) => n == 0 ? Icon(icono) : Badge.count(count: n, child: Icon(icono));

    final destinos = <({IconData icono, IconData activo, String texto, int insignia})>[
      (icono: Icons.calendar_today_outlined, activo: Icons.calendar_today, texto: 'Agenda', insignia: 0),
      (icono: Icons.people_outline, activo: Icons.people, texto: 'Pacientes', insignia: 0),
      (icono: Icons.add, activo: Icons.add, texto: 'Nueva cita', insignia: 0),
      (icono: Icons.inventory_2_outlined, activo: Icons.inventory_2, texto: 'Inventario', insignia: alertasInv),
      (icono: Icons.more_horiz, activo: Icons.more_horiz, texto: 'Más', insignia: pendientes),
    ];

    Widget botonNuevo() => Container(
          width: 48,
          height: 40,
          decoration: BoxDecoration(
            color: puedeAgendar ? AppColores.primario : AppColores.borde,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        );

    if (ancho >= 900) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _indiceVisual,
              onDestinationSelected: (i) => _seleccionar(context, i, puedeAgendar),
              labelType: NavigationRailLabelType.all,
              backgroundColor: Colors.white,
              indicatorColor: AppColores.primarioClaro,
              leading: const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: LogoApp(tamano: 44)),
              destinations: [
                for (var i = 0; i < destinos.length; i++)
                  NavigationRailDestination(
                    icon: i == 2 ? botonNuevo() : conInsignia(destinos[i].icono, destinos[i].insignia),
                    selectedIcon: i == 2 ? botonNuevo() : Icon(destinos[i].activo),
                    label: Text(destinos[i].texto),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: shell),
          ],
        ),
      );
    }

    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indiceVisual,
        onDestinationSelected: (i) => _seleccionar(context, i, puedeAgendar),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (var i = 0; i < destinos.length; i++)
            NavigationDestination(
              icon: i == 2 ? botonNuevo() : conInsignia(destinos[i].icono, destinos[i].insignia),
              selectedIcon: i == 2 ? botonNuevo() : Icon(destinos[i].activo, color: AppColores.primario),
              label: i == 2 ? '' : destinos[i].texto,
            ),
        ],
      ),
    );
  }
}
