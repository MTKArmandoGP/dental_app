import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/app_theme.dart';

/// Abre la cámara y devuelve el primer código de barras leído (o el capturado a mano).
Future<String?> escanearCodigo(BuildContext context, {String titulo = 'Escanear código'}) {
  return Navigator.of(context, rootNavigator: true).push<String>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => EscanerScreen(titulo: titulo)),
  );
}

class EscanerScreen extends StatefulWidget {
  const EscanerScreen({super.key, this.titulo = 'Escanear código'});
  final String titulo;

  @override
  State<EscanerScreen> createState() => _EscanerScreenState();
}

class _EscanerScreenState extends State<EscanerScreen> {
  // Formatos usados en empaques de material dental y etiquetas internas
  final _controller = MobileScannerController(
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.qrCode,
      BarcodeFormat.dataMatrix,
    ],
  );
  bool _leido = false;
  bool _linterna = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _alDetectar(BarcodeCapture captura) {
    if (_leido) return;
    for (final b in captura.barcodes) {
      final valor = b.rawValue?.trim();
      if (valor != null && valor.isNotEmpty) {
        _leido = true;
        Navigator.of(context).pop(valor);
        return;
      }
    }
  }

  Future<void> _capturaManual() async {
    final ctrl = TextEditingController();
    final valor = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Escribir código'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Código de barras o código interno'),
          onSubmitted: (v) => Navigator.pop(context, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: const Text('Buscar')),
        ],
      ),
    );
    if (valor != null && valor.isNotEmpty && mounted) Navigator.of(context).pop(valor);
  }

  @override
  Widget build(BuildContext context) {
    final ventana = MediaQuery.sizeOf(context);
    final ancho = (ventana.width * 0.78).clamp(200.0, 380.0);
    final marco = Rect.fromCenter(center: Offset(ventana.width / 2, ventana.height * 0.42), width: ancho, height: ancho * 0.6);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.titulo, style: const TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            tooltip: 'Linterna',
            icon: Icon(_linterna ? Icons.flash_on : Icons.flash_off),
            onPressed: () async {
              await _controller.toggleTorch();
              if (mounted) setState(() => _linterna = !_linterna);
            },
          ),
          IconButton(tooltip: 'Cambiar cámara', icon: const Icon(Icons.cameraswitch_outlined), onPressed: _controller.switchCamera),
        ],
      ),
      extendBodyBehindAppBar: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            scanWindow: marco,
            onDetect: _alDetectar,
            errorBuilder: (context, error) => _SinCamara(mensaje: _mensajeError(error), onManual: _capturaManual),
          ),
          IgnorePointer(child: CustomPaint(painter: _MarcoPainter(marco))),
          Positioned(
            left: 24,
            right: 24,
            bottom: 32,
            child: Column(
              children: [
                const Text(
                  'Centra el código de barras dentro del recuadro',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 15),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white70)),
                  onPressed: _capturaManual,
                  icon: const Icon(Icons.keyboard_outlined),
                  label: const Text('Escribir código'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _mensajeError(MobileScannerException e) => switch (e.errorCode) {
        MobileScannerErrorCode.permissionDenied => 'Sin permiso para usar la cámara. Actívalo en los ajustes del teléfono.',
        MobileScannerErrorCode.unsupported => 'Este dispositivo no permite escanear con la cámara.',
        _ => 'No se pudo abrir la cámara.',
      };
}

class _SinCamara extends StatelessWidget {
  const _SinCamara({required this.mensaje, required this.onManual});
  final String mensaje;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Colors.black,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.no_photography_outlined, color: Colors.white54, size: 56),
              const SizedBox(height: 12),
              Text(mensaje, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
              const SizedBox(height: 8),
              const Text(
                'También puedes usar un lector de código de barras USB o Bluetooth en el buscador de inventario.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 13),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(onPressed: onManual, icon: const Icon(Icons.keyboard_outlined), label: const Text('Escribir código')),
            ]),
          ),
        ),
      );
}

/// Oscurece todo menos el recuadro de lectura.
class _MarcoPainter extends CustomPainter {
  _MarcoPainter(this.marco);
  final Rect marco;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(marco, const Radius.circular(16));
    final fondo = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(r)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(fondo, Paint()..color = Colors.black.withValues(alpha: 0.55));
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = AppColores.primario,
    );
  }

  @override
  bool shouldRepaint(_MarcoPainter old) => old.marco != marco;
}
