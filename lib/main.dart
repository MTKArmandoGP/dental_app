import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/notificaciones/notificaciones_sistema.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'state/avisos_provider.dart';
import 'state/base_providers.dart';

final notificacionesSistema = NotificacionesSistema();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await notificacionesSistema.inicializar();
  runApp(ProviderScope(
    overrides: [mostrarAvisoProvider.overrideWithValue(notificacionesSistema.mostrar)],
    child: const GestionDentalApp(),
  ));
}

class GestionDentalApp extends ConsumerStatefulWidget {
  const GestionDentalApp({super.key});

  @override
  ConsumerState<GestionDentalApp> createState() => _GestionDentalAppState();
}

class _GestionDentalAppState extends ConsumerState<GestionDentalApp> {
  String? _rutaPendiente;

  @override
  void initState() {
    super.initState();
    // Al tocar una notificación se abre su pantalla (o se guarda hasta iniciar sesión).
    notificacionesSistema.alTocar = (ruta) {
      if (ref.read(sesionProvider) != null) {
        ref.read(routerProvider).go(ruta);
      } else {
        _rutaPendiente = ruta;
      }
    };
    _rutaPendiente = notificacionesSistema.rutaInicial;
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    // Al iniciar sesión: pedir permiso de notificaciones y abrir la ruta pendiente.
    ref.listen<Sesion?>(sesionProvider, (anterior, actual) {
      if (anterior == null && actual != null) {
        notificacionesSistema.pedirPermiso();
        final ruta = _rutaPendiente;
        if (ruta != null) {
          _rutaPendiente = null;
          WidgetsBinding.instance.addPostFrameCallback((_) => router.go(ruta));
        }
      }
    });

    return MaterialApp.router(
      title: 'Gestión Dental',
      debugShowCheckedModeBanner: false,
      theme: temaClaro(),
      routerConfig: router,
      locale: const Locale('es', 'MX'),
      supportedLocales: const [Locale('es', 'MX'), Locale('es')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
