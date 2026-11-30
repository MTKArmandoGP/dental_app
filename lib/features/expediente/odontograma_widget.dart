import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/expediente.dart';

typedef AlTocarSuperficie = void Function(int pieza, Superficie superficie);

/// Odontograma con nomenclatura FDI. Cada pieza tiene 5 superficies tocables.
class Odontograma extends StatelessWidget {
  const Odontograma({
    super.key,
    required this.registros,
    this.seleccionada,
    this.onTap,
    this.temporal = false,
    this.tamanoMaximo = 44,
  });

  final List<RegistroDental> registros;
  final int? seleccionada;
  final AlTocarSuperficie? onTap;
  final bool temporal;
  final double tamanoMaximo;

  @override
  Widget build(BuildContext context) {
    final supDer = temporal ? Fdi.temporalSupDer : Fdi.superiorDerecho;
    final supIzq = temporal ? Fdi.temporalSupIzq : Fdi.superiorIzquierdo;
    final infDer = temporal ? Fdi.temporalInfDer : Fdi.inferiorDerecho;
    final infIzq = temporal ? Fdi.temporalInfIzq : Fdi.inferiorIzquierdo;

    return LayoutBuilder(builder: (context, c) {
      const separacion = 3.0;
      const huecoCentral = 14.0;
      final porFila = supDer.length;
      final ancho = c.maxWidth.isFinite ? c.maxWidth : 400.0;
      // Dos filas de 16 en tableta; cuatro filas de 8 en teléfono.
      final dosFilas = ancho >= (porFila * 2) * 36 + huecoCentral;
      final piezasPorFila = dosFilas ? porFila * 2 : porFila;
      final disponible = ancho - (piezasPorFila - 1) * separacion - (dosFilas ? huecoCentral : 0);
      final t = math.min(tamanoMaximo, disponible / piezasPorFila).floorToDouble();

      Widget fila(List<int> piezas, {required bool superior}) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < piezas.length; i++) ...[
                if (i > 0) const SizedBox(width: separacion),
                _Pieza(
                  numero: piezas[i],
                  tamano: t,
                  registros: registros.where((r) => r.pieza == piezas[i]).toList(),
                  seleccionada: seleccionada == piezas[i],
                  numeroArriba: superior,
                  onTap: onTap,
                ),
              ],
            ],
          );

      Widget arcada(List<int> der, List<int> izq, {required bool superior}) => dosFilas
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [fila(der, superior: superior), const SizedBox(width: huecoCentral), fila(izq, superior: superior)],
            )
          : Column(children: [fila(der, superior: superior), const SizedBox(height: 6), fila(izq, superior: superior)]);

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _EtiquetaArcada(dosFilas ? 'Superior   ·   derecho | izquierdo' : 'Superior derecho · izquierdo'),
          arcada(supDer, supIzq, superior: true),
          const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider()),
          arcada(infDer, infIzq, superior: false),
          _EtiquetaArcada(dosFilas ? 'Inferior   ·   derecho | izquierdo' : 'Inferior derecho · izquierdo'),
        ],
      );
    });
  }
}

class _EtiquetaArcada extends StatelessWidget {
  const _EtiquetaArcada(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(texto, style: const TextStyle(fontSize: 11, color: AppColores.tenue)),
      );
}

class _Pieza extends StatelessWidget {
  const _Pieza({
    required this.numero,
    required this.tamano,
    required this.registros,
    required this.seleccionada,
    required this.numeroArriba,
    this.onTap,
  });

  final int numero;
  final double tamano;
  final List<RegistroDental> registros;
  final bool seleccionada;
  final bool numeroArriba;
  final AlTocarSuperficie? onTap;

  @override
  Widget build(BuildContext context) {
    final etiqueta = Text(
      '$numero',
      style: TextStyle(
        fontSize: 10,
        fontWeight: seleccionada ? FontWeight.w700 : FontWeight.w400,
        color: seleccionada ? AppColores.primario : AppColores.tenue,
      ),
    );
    final dibujo = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: onTap == null ? null : (d) => onTap!(numero, superficieEnPunto(numero, d.localPosition, tamano)),
      child: CustomPaint(
        size: Size.square(tamano),
        painter: PiezaPainter(numero: numero, registros: registros, seleccionada: seleccionada),
      ),
    );
    return Semantics(
      label: 'Pieza $numero',
      button: onTap != null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: numeroArriba ? [etiqueta, const SizedBox(height: 2), dibujo] : [dibujo, const SizedBox(height: 2), etiqueta],
      ),
    );
  }
}

/// Convierte el punto tocado en la superficie dental correspondiente.
Superficie superficieEnPunto(int pieza, Offset p, double tamano) {
  final q = tamano * 0.3;
  if (p.dx > q && p.dx < tamano - q && p.dy > q && p.dy < tamano - q) return Superficie.o;
  final dx = p.dx - tamano / 2;
  final dy = p.dy - tamano / 2;
  final superior = Fdi.esSuperior(pieza);
  if (dy.abs() >= dx.abs()) {
    final arriba = dy < 0;
    // Superiores: arriba vestibular, abajo palatino. Inferiores: arriba lingual, abajo vestibular.
    return superior == arriba ? Superficie.v : Superficie.l;
  }
  final derecha = dx > 0;
  return derecha == Fdi.mesialALaDerecha(pieza) ? Superficie.m : Superficie.d;
}

class PiezaPainter extends CustomPainter {
  PiezaPainter({required this.numero, required this.registros, required this.seleccionada});

  final int numero;
  final List<RegistroDental> registros;
  final bool seleccionada;

  Color? _colorSuperficie(Superficie s) {
    RegistroDental? r;
    for (final x in registros) {
      if (x.hallazgo.porSuperficie && x.superficie == s) {
        // La caries tiene prioridad visual sobre restauraciones
        if (r == null || x.hallazgo == Hallazgo.caries) r = x;
      }
    }
    if (r == null) return null;
    final c = Color(r.hallazgo.color);
    return r.estado == EstadoHallazgo.planificado ? c.withValues(alpha: 0.4) : c;
  }

  RegistroDental? _completo(Hallazgo h) {
    for (final x in registros) {
      if (x.hallazgo == h) return x;
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final q = s * 0.3;
    final superior = Fdi.esSuperior(numero);
    final mesialDer = Fdi.mesialALaDerecha(numero);

    final arriba = superior ? Superficie.v : Superficie.l;
    final abajo = superior ? Superficie.l : Superficie.v;
    final izquierda = mesialDer ? Superficie.d : Superficie.m;
    final derecha = mesialDer ? Superficie.m : Superficie.d;

    final trazo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF90A0AA);

    void region(List<Offset> puntos, Superficie sup) {
      final path = Path()..addPolygon(puntos, true);
      canvas.drawPath(path, Paint()..color = _colorSuperficie(sup) ?? Colors.white);
      canvas.drawPath(path, trazo);
    }

    region([Offset.zero, Offset(s, 0), Offset(s - q, q), Offset(q, q)], arriba);
    region([Offset(0, s), Offset(s, s), Offset(s - q, s - q), Offset(q, s - q)], abajo);
    region([Offset.zero, Offset(q, q), Offset(q, s - q), Offset(0, s)], izquierda);
    region([Offset(s, 0), Offset(s - q, q), Offset(s - q, s - q), Offset(s, s)], derecha);
    region([Offset(q, q), Offset(s - q, q), Offset(s - q, s - q), Offset(q, s - q)], Superficie.o);

    Paint linea(Hallazgo h, RegistroDental r, {double grosor = 2.5}) {
      final c = Color(h.color);
      return Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor
        ..strokeCap = StrokeCap.round
        ..color = r.estado == EstadoHallazgo.planificado ? c.withValues(alpha: 0.5) : c;
    }

    final corona = _completo(Hallazgo.corona);
    if (corona != null) {
      canvas.drawCircle(Offset(s / 2, s / 2), s / 2 - 2, linea(Hallazgo.corona, corona, grosor: 3));
    }
    final endo = _completo(Hallazgo.endodoncia);
    if (endo != null) {
      final p = linea(Hallazgo.endodoncia, endo, grosor: 3.5);
      canvas.drawLine(Offset(s / 2, superior ? 2 : s - 2), Offset(s / 2, s / 2), p);
      canvas.drawCircle(Offset(s / 2, s / 2), 3, p..style = PaintingStyle.fill);
    }
    final implante = _completo(Hallazgo.implante);
    if (implante != null) {
      final p = linea(Hallazgo.implante, implante, grosor: 2.5);
      for (var i = 1; i <= 3; i++) {
        final y = s * i / 4;
        canvas.drawLine(Offset(s * 0.3, y), Offset(s * 0.7, y), p);
      }
    }
    final protesis = _completo(Hallazgo.protesis);
    if (protesis != null) {
      final p = linea(Hallazgo.protesis, protesis, grosor: 3);
      canvas.drawLine(Offset(0, s / 2 - 4), Offset(s, s / 2 - 4), p);
      canvas.drawLine(Offset(0, s / 2 + 4), Offset(s, s / 2 + 4), p);
    }
    for (final h in [Hallazgo.ausente, Hallazgo.extraccionIndicada]) {
      final r = _completo(h);
      if (r == null) continue;
      final p = linea(h, r, grosor: 2.8);
      canvas.drawLine(const Offset(3, 3), Offset(s - 3, s - 3), p);
      canvas.drawLine(Offset(s - 3, 3), Offset(3, s - 3), p);
    }

    if (seleccionada) {
      canvas.drawRect(
        Rect.fromLTWH(0.5, 0.5, s - 1, s - 1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = AppColores.primario,
      );
    }
  }

  @override
  bool shouldRepaint(PiezaPainter old) =>
      old.seleccionada != seleccionada || old.registros.length != registros.length || !_iguales(old.registros, registros);

  static bool _iguales(List<RegistroDental> a, List<RegistroDental> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id || a[i].estado != b[i].estado) return false;
    }
    return true;
  }
}

/// Leyenda de colores.
class LeyendaOdontograma extends StatelessWidget {
  const LeyendaOdontograma({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [Hallazgo.caries, Hallazgo.resina, Hallazgo.sellador, Hallazgo.endodoncia, Hallazgo.corona, Hallazgo.ausente];
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (final h in items)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: Color(h.color), borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 4),
            Text(h.etiqueta, style: const TextStyle(fontSize: 11, color: AppColores.tenue)),
          ]),
        const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.opacity, size: 12, color: AppColores.tenue),
          SizedBox(width: 2),
          Text('Tenue = planificado', style: TextStyle(fontSize: 11, color: AppColores.tenue)),
        ]),
      ],
    );
  }
}
