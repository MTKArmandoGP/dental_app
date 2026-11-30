import 'package:flutter/material.dart';

import '../../data/models/cita.dart';
import '../../data/models/inventario.dart';
import '../theme/app_theme.dart';

/// Tarjeta blanca con borde, como en los mockups.
class Tarjeta extends StatelessWidget {
  const Tarjeta({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(14), this.color, this.colorBorde});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? colorBorde;

  @override
  Widget build(BuildContext context) {
    final radio = BorderRadius.circular(16);
    return Material(
      color: color ?? Colors.white,
      borderRadius: radio,
      child: InkWell(
        borderRadius: radio,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(borderRadius: radio, border: Border.all(color: colorBorde ?? AppColores.borde)),
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

/// Etiqueta de color tipo "pill".
class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, {super.key, required this.color, required this.fondo, this.icono});

  final String texto;
  final Color color;
  final Color fondo;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[Icon(icono, size: 12, color: color), const SizedBox(width: 3)],
          Text(texto, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

({Color color, Color fondo}) coloresEstadoCita(EstadoCita e, {bool sinRespuesta = false}) {
  if (sinRespuesta) return (color: AppColores.aviso, fondo: AppColores.avisoClaro);
  return switch (e) {
    EstadoCita.confirmada || EstadoCita.atendida => (color: AppColores.exito, fondo: AppColores.exitoClaro),
    EstadoCita.enSala || EstadoCita.enConsulta => (color: AppColores.primario, fondo: AppColores.primarioClaro),
    EstadoCita.cancelada || EstadoCita.noAsistio => (color: AppColores.peligro, fondo: AppColores.peligroClaro),
    EstadoCita.reagendada => (color: AppColores.tenue, fondo: AppColores.gris),
    EstadoCita.agendada => (color: AppColores.azul, fondo: AppColores.azulClaro),
  };
}

class EtiquetaEstadoCita extends StatelessWidget {
  const EtiquetaEstadoCita(this.cita, {super.key});
  final Cita cita;

  @override
  Widget build(BuildContext context) {
    final c = coloresEstadoCita(cita.estado, sinRespuesta: cita.sinRespuesta);
    final texto = cita.sinRespuesta
        ? 'Sin respuesta'
        : (cita.estado == EstadoCita.confirmada && cita.confirmacionCanal == 'whatsapp' ? 'Confirmó' : cita.estado.etiqueta);
    return Etiqueta(
      texto,
      color: c.color,
      fondo: c.fondo,
      icono: cita.estado == EstadoCita.confirmada ? Icons.check : null,
    );
  }
}

({Color color, Color fondo, String texto}) coloresExistencia(EstadoExistencia e) => switch (e) {
      EstadoExistencia.ok => (color: AppColores.exito, fondo: AppColores.exitoClaro, texto: 'OK'),
      EstadoExistencia.bajoMinimo => (color: AppColores.peligro, fondo: AppColores.peligroClaro, texto: 'Bajo mínimo'),
      EstadoExistencia.caducaPronto => (color: AppColores.aviso, fondo: AppColores.avisoClaro, texto: 'Caduca pronto'),
    };

class Avatar extends StatelessWidget {
  const Avatar(this.iniciales, {super.key, this.tamano = 40, this.color = AppColores.primario});
  final String iniciales;
  final double tamano;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.13), shape: BoxShape.circle),
      child: Text(
        iniciales,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: tamano * 0.36),
      ),
    );
  }
}

class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.texto, {super.key, this.accion});
  final String texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              texto.toUpperCase(),
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColores.tenue, letterSpacing: 0.5),
            ),
          ),
          ?accion,
        ],
      ),
    );
  }
}

class BannerAlerta extends StatelessWidget {
  const BannerAlerta(this.texto, {super.key, this.icono = Icons.warning_amber_rounded, this.color = AppColores.peligro, this.fondo = AppColores.peligroClaro});
  final String texto;
  final IconData icono;
  final Color color;
  final Color fondo;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icono, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(texto, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13))),
        ],
      ),
    );
  }
}

class BarraNivel extends StatelessWidget {
  const BarraNivel({super.key, required this.valor, this.color = AppColores.primario, this.alto = 8});
  final double valor;
  final Color color;
  final double alto;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(alto),
      child: LinearProgressIndicator(
        value: valor.clamp(0, 1).toDouble(),
        minHeight: alto,
        color: color,
        backgroundColor: const Color(0xFFE8EDF0),
      ),
    );
  }
}

class Vacio extends StatelessWidget {
  const Vacio({super.key, required this.icono, required this.mensaje, this.accion});
  final IconData icono;
  final String mensaje;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 48, color: AppColores.tenue.withValues(alpha: 0.5)),
            const SizedBox(height: 12),
            Text(mensaje, textAlign: TextAlign.center, style: const TextStyle(color: AppColores.tenue)),
            if (accion != null) ...[const SizedBox(height: 16), accion!],
          ],
        ),
      ),
    );
  }
}

/// Campo que abre un selector al tocarlo (en lugar de un dropdown).
class CampoSelector extends StatelessWidget {
  const CampoSelector({super.key, required this.etiqueta, this.valor, this.placeholder = 'Seleccionar', required this.onTap, this.icono});
  final String etiqueta;
  final String? valor;
  final String placeholder;
  final VoidCallback onTap;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          if (icono != null) ...[Icon(icono, color: AppColores.tenue, size: 20), const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(etiqueta, style: const TextStyle(fontSize: 11.5, color: AppColores.tenue)),
                const SizedBox(height: 2),
                Text(
                  valor ?? placeholder,
                  style: TextStyle(fontSize: 15, color: valor == null ? AppColores.tenue : AppColores.texto),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const Icon(Icons.expand_more, color: AppColores.tenue),
        ],
      ),
    );
  }
}

/// Fila de dato: etiqueta tenue y valor.
class FilaDato extends StatelessWidget {
  const FilaDato(this.etiqueta, this.valor, {super.key, this.negrita = false, this.colorValor});
  final String etiqueta;
  final String valor;
  final bool negrita;
  final Color? colorValor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(etiqueta, style: const TextStyle(color: AppColores.tenue, fontSize: 14))),
          Text(
            valor,
            style: TextStyle(fontSize: 14, fontWeight: negrita ? FontWeight.w700 : FontWeight.w500, color: colorValor ?? AppColores.texto),
          ),
        ],
      ),
    );
  }
}

/// Selector en hoja inferior con búsqueda. Devuelve el elemento elegido o null.
Future<T?> mostrarSelector<T>(
  BuildContext context, {
  required String titulo,
  required List<T> opciones,
  required String Function(T) etiqueta,
  String Function(T)? subtitulo,
  Widget Function(T)? icono,
  bool conBusqueda = true,
  Widget? accionExtra,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (context) => _HojaSelector<T>(
      titulo: titulo,
      opciones: opciones,
      etiqueta: etiqueta,
      subtitulo: subtitulo,
      icono: icono,
      conBusqueda: conBusqueda,
      accionExtra: accionExtra,
    ),
  );
}

class _HojaSelector<T> extends StatefulWidget {
  const _HojaSelector({
    required this.titulo,
    required this.opciones,
    required this.etiqueta,
    this.subtitulo,
    this.icono,
    required this.conBusqueda,
    this.accionExtra,
  });

  final String titulo;
  final List<T> opciones;
  final String Function(T) etiqueta;
  final String Function(T)? subtitulo;
  final Widget Function(T)? icono;
  final bool conBusqueda;
  final Widget? accionExtra;

  @override
  State<_HojaSelector<T>> createState() => _HojaSelectorState<T>();
}

class _HojaSelectorState<T> extends State<_HojaSelector<T>> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final lista = q.isEmpty
        ? widget.opciones
        : widget.opciones
            .where((o) =>
                widget.etiqueta(o).toLowerCase().contains(q) ||
                (widget.subtitulo?.call(o).toLowerCase().contains(q) ?? false))
            .toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Row(
              children: [
                Expanded(child: Text(widget.titulo, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                if (widget.accionExtra != null) widget.accionExtra!,
              ],
            ),
          ),
          if (widget.conBusqueda)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                autofocus: false,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar…'),
                onChanged: (v) => setState(() => _q = v),
              ),
            ),
          Expanded(
            child: lista.isEmpty
                ? const Vacio(icono: Icons.search_off, mensaje: 'Sin resultados')
                : ListView.separated(
                    controller: controller,
                    itemCount: lista.length,
                    separatorBuilder: (_, _) => const Divider(indent: 16, endIndent: 16),
                    itemBuilder: (context, i) {
                      final o = lista[i];
                      return ListTile(
                        leading: widget.icono?.call(o),
                        title: Text(widget.etiqueta(o)),
                        subtitle: widget.subtitulo == null ? null : Text(widget.subtitulo!(o)),
                        onTap: () => Navigator.of(context).pop(o),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

void mostrarMensaje(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(texto),
      backgroundColor: error ? AppColores.peligro : AppColores.oscuro,
    ));
}

Future<bool> confirmar(BuildContext context, {required String titulo, required String mensaje, String aceptar = 'Aceptar', bool peligro = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: Text(mensaje),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(
          style: peligro ? FilledButton.styleFrom(backgroundColor: AppColores.peligro) : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(aceptar),
        ),
      ],
    ),
  );
  return r ?? false;
}
