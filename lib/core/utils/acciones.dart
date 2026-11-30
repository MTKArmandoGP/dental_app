import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/comunes.dart';

/// Abre el marcador del teléfono.
Future<void> llamar(BuildContext context, String telefono) async {
  final ok = await launchUrl(Uri(scheme: 'tel', path: telefono));
  if (!ok && context.mounted) mostrarMensaje(context, 'No se pudo abrir el marcador', error: true);
}

/// Abre un chat de WhatsApp con el número (fuera de la API, desde el teléfono del usuario).
Future<void> abrirWhatsapp(BuildContext context, String telefono) async {
  final digitos = telefono.replaceAll(RegExp(r'[^0-9]'), '');
  final ok = await launchUrl(Uri.parse('https://wa.me/$digitos'), mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) mostrarMensaje(context, 'No se pudo abrir WhatsApp', error: true);
}
