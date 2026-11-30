import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Notificaciones del sistema operativo (barra de notificaciones de Android / iOS).
///
/// En esta versión se generan dentro de la app (al agendar, confirmar, cancelar o al bajar el
/// inventario). Cuando exista el backend, las mismas llegarán como push de Firebase Cloud Messaging
/// y se mostrarán con este mismo servicio cuando la app esté abierta.
class NotificacionesSistema {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _listo = false;
  int _siguienteId = 1;

  /// Se llama al tocar una notificación con la ruta de la pantalla a abrir.
  void Function(String ruta)? alTocar;

  /// Ruta de la notificación que abrió la app (si se abrió desde una notificación).
  String? rutaInicial;

  static bool get soportado =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  static const _canalAndroid = AndroidNotificationDetails(
    'avisos_consultorio',
    'Avisos del consultorio',
    channelDescription: 'Citas nuevas, confirmaciones por WhatsApp, cancelaciones e inventario',
    importance: Importance.high,
    priority: Priority.high,
    color: Color(0xFF0E7C86),
    category: AndroidNotificationCategory.reminder,
  );

  Future<void> inicializar() async {
    if (!soportado || _listo) return;
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    void respuesta(NotificationResponse r) {
      final ruta = r.payload;
      if (ruta != null && ruta.isNotEmpty) alTocar?.call(ruta);
    }

    try {
      await _inicializarPlugin(ios, respuesta);
    } catch (e) {
      // Sin plugin (pruebas automáticas, escritorio) la app sigue funcionando sin avisos del sistema
      debugPrint('Notificaciones del sistema no disponibles: $e');
      return;
    }
    _listo = true;

    final lanzamiento = await _plugin.getNotificationAppLaunchDetails();
    if (lanzamiento?.didNotificationLaunchApp ?? false) {
      rutaInicial = lanzamiento?.notificationResponse?.payload;
    }
  }

  Future<void> _inicializarPlugin(DarwinInitializationSettings ios, void Function(NotificationResponse) respuesta) async {
    try {
      // Ícono monocromático propio (android/app/src/main/res/drawable-*/ic_notificacion.png)
      await _plugin.initialize(
        settings: InitializationSettings(android: const AndroidInitializationSettings('ic_notificacion'), iOS: ios),
        onDidReceiveNotificationResponse: respuesta,
      );
    } on PlatformException {
      // Si aún no se copió el ícono de notificación, se usa el ícono de la app
      await _plugin.initialize(
        settings: InitializationSettings(android: const AndroidInitializationSettings('@mipmap/ic_launcher'), iOS: ios),
        onDidReceiveNotificationResponse: respuesta,
      );
    }
  }

  /// Android 13+ e iOS piden permiso explícito para mostrar notificaciones.
  Future<bool> pedirPermiso() async {
    if (!soportado) return false;
    await inicializar();
    if (!_listo) return false;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
  }

  Future<void> mostrar(String titulo, String cuerpo, String? ruta) async {
    if (!soportado) return;
    await inicializar();
    if (!_listo) return;
    try {
      await _plugin.show(
        id: _siguienteId++,
        title: titulo,
        body: cuerpo,
        payload: ruta,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _canalAndroid.channelId,
            _canalAndroid.channelName,
            channelDescription: _canalAndroid.channelDescription,
            importance: _canalAndroid.importance,
            priority: _canalAndroid.priority,
            color: _canalAndroid.color,
            category: _canalAndroid.category,
            styleInformation: BigTextStyleInformation(cuerpo),
          ),
          iOS: const DarwinNotificationDetails(presentAlert: true, presentBanner: true, presentSound: true),
        ),
      );
    } on PlatformException catch (e) {
      debugPrint('No se pudo mostrar la notificación: ${e.message}');
    }
  }
}
