import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/agenda/agenda_screen.dart';
import '../../features/agenda/nueva_cita_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/cobros/registrar_pago_screen.dart';
import '../../features/expediente/nota_evolucion_screen.dart';
import '../../features/expediente/odontograma_screen.dart';
import '../../features/inventario/inventario_screen.dart';
import '../../features/inventario/material_detalle_screen.dart';
import '../../features/inventario/material_form_screen.dart';
import '../../features/mas/conversacion_screen.dart';
import '../../features/mas/conversaciones_screen.dart';
import '../../features/mas/mas_screen.dart';
import '../../features/mas/notificaciones_screen.dart';
import '../../features/pacientes/paciente_detalle_screen.dart';
import '../../features/pacientes/paciente_form_screen.dart';
import '../../features/pacientes/pacientes_screen.dart';
import '../../features/shell/home_shell.dart';
import '../../state/base_providers.dart';

/// Avisa a GoRouter cuando cambia la sesión para reevaluar la redirección.
class _RefrescoSesion extends ChangeNotifier {
  _RefrescoSesion(Ref ref) {
    ref.listen<Sesion?>(sesionProvider, (_, _) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresco = _RefrescoSesion(ref);
  ref.onDispose(refresco.dispose);

  return GoRouter(
    initialLocation: '/agenda',
    refreshListenable: refresco,
    redirect: (context, state) {
      final conSesion = ref.read(sesionProvider) != null;
      final enLogin = state.matchedLocation == '/login';
      if (!conSesion) return enLogin ? null : '/login';
      if (enLogin) return '/agenda';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),

      // Pestañas principales con su propia pila de navegación
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/agenda', builder: (context, state) => const AgendaScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/pacientes',
              builder: (context, state) => const PacientesScreen(),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (context, state) => PacienteDetalleScreen(
                    pacienteId: state.pathParameters['id']!,
                    pestanaInicial: state.uri.queryParameters['tab'],
                  ),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/inventario',
              builder: (context, state) => const InventarioScreen(),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (context, state) => MaterialDetalleScreen(materialId: state.pathParameters['id']!),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/mas',
              builder: (context, state) => const MasScreen(),
              routes: [
                GoRoute(path: 'notificaciones', builder: (context, state) => const NotificacionesScreen()),
                GoRoute(
                  path: 'mensajes',
                  builder: (context, state) => const ConversacionesScreen(),
                  routes: [
                    GoRoute(
                      path: ':id',
                      builder: (context, state) => ConversacionScreen(conversacionId: state.pathParameters['id']!),
                    ),
                  ],
                ),
              ],
            ),
          ]),
        ],
      ),

      // Pantallas completas que se abren encima de las pestañas
      GoRoute(
        path: '/cita/nueva',
        builder: (context, state) => NuevaCitaScreen(
          pacienteId: state.uri.queryParameters['paciente'],
          reagendarId: state.uri.queryParameters['reagendar'],
        ),
      ),
      GoRoute(
        path: '/paciente/nuevo',
        builder: (context, state) => const PacienteFormScreen(),
      ),
      GoRoute(
        path: '/paciente/:id/editar',
        builder: (context, state) => PacienteFormScreen(pacienteId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/paciente/:id/odontograma',
        builder: (context, state) => OdontogramaScreen(pacienteId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/paciente/:id/nota',
        builder: (context, state) => NotaEvolucionScreen(
          pacienteId: state.pathParameters['id']!,
          notaId: state.uri.queryParameters['nota'],
          adendaDe: state.uri.queryParameters['adenda'],
          citaId: state.uri.queryParameters['cita'],
        ),
      ),
      GoRoute(
        path: '/material/nuevo',
        builder: (context, state) => MaterialFormScreen(codigoBarras: state.uri.queryParameters['codigo']),
      ),
      GoRoute(
        path: '/material/:id/editar',
        builder: (context, state) => MaterialFormScreen(materialId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/paciente/:id/pago',
        builder: (context, state) => RegistrarPagoScreen(pacienteId: state.pathParameters['id']!),
      ),
    ],
  );
});
