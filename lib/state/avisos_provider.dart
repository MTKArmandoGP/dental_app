import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Muestra un aviso del sistema operativo (notificación en la barra del teléfono).
/// Por defecto no hace nada; main.dart lo reemplaza por la implementación real
/// (flutter_local_notifications) y las pruebas pueden reemplazarlo por un registro.
typedef MostrarAviso = Future<void> Function(String titulo, String cuerpo, String? ruta);

final mostrarAvisoProvider = Provider<MostrarAviso>((ref) => (titulo, cuerpo, ruta) async {});

/// Modo demostración: simula que el paciente contesta por WhatsApp unos segundos después
/// de recibir la confirmación o el recordatorio. Se apaga al conectar la API real.
class SimulacionNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void cambiar(bool activa) => state = activa;
}

final simulacionDemoProvider = NotifierProvider<SimulacionNotifier, bool>(SimulacionNotifier.new);

/// Segundos que tarda el "paciente" en responder en la simulación.
const segundosRespuestaSimulada = 8;
