import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/cobros.dart';
import '../../state/cobros_provider.dart';
import '../../state/mensajes_provider.dart';
import '../../state/pacientes_provider.dart';

class RegistrarPagoScreen extends ConsumerStatefulWidget {
  const RegistrarPagoScreen({super.key, required this.pacienteId});
  final String pacienteId;

  @override
  ConsumerState<RegistrarPagoScreen> createState() => _RegistrarPagoScreenState();
}

class _RegistrarPagoScreenState extends ConsumerState<RegistrarPagoScreen> {
  final _monto = TextEditingController();
  final _referencia = TextEditingController();
  MetodoPago _metodo = MetodoPago.efectivo;
  bool _reciboWa = true;
  final _recibido = TextEditingController();

  @override
  void initState() {
    super.initState();
    final saldo = ref.read(cuentaPacienteProvider(widget.pacienteId)).saldo;
    if (saldo > 0) _monto.text = saldo.toStringAsFixed(2);
    final p = ref.read(pacientesProvider.notifier).porId(widget.pacienteId);
    _reciboWa = p?.puedeRecibirWhatsapp ?? false;
  }

  @override
  void dispose() {
    _monto.dispose();
    _referencia.dispose();
    _recibido.dispose();
    super.dispose();
  }

  double get _valor => double.tryParse(_monto.text.replaceAll(',', '')) ?? 0;

  Future<void> _cobrar() async {
    final monto = _valor;
    final saldo = ref.read(cuentaPacienteProvider(widget.pacienteId)).saldo;
    if (monto <= 0) {
      mostrarMensaje(context, 'Escribe un monto mayor a cero', error: true);
      return;
    }
    if (monto > saldo + 0.001) {
      final ok = await confirmar(
        context,
        titulo: 'Pago mayor al saldo',
        mensaje: 'El monto supera el saldo (${moneda(saldo)}). La diferencia quedará como saldo a favor. ¿Continuar?',
        aceptar: 'Registrar',
      );
      if (!ok || !mounted) return;
    }
    final pago = ref.read(cobrosProvider.notifier).registrarPago(
          pacienteId: widget.pacienteId,
          monto: monto,
          metodo: _metodo,
          referencia: _referencia.text.trim().isEmpty ? null : _referencia.text.trim(),
        );
    final p = ref.read(pacientesProvider.notifier).porId(widget.pacienteId);
    final nuevoSaldo = ref.read(cuentaPacienteProvider(widget.pacienteId)).saldo;
    if (_reciboWa && p != null && p.puedeRecibirWhatsapp) {
      ref.read(conversacionesProvider.notifier).registrarEnvio(
            telefono: p.telefonoNotificaciones!,
            nombre: p.nombreCorto,
            pacienteId: p.id,
            texto: 'Hola ${p.nombre}, recibimos tu pago de ${moneda(monto)} (${_metodo.etiqueta}). '
                'Recibo ${pago.folio}. Saldo actual: ${moneda(nuevoSaldo)}. ¡Gracias!',
          );
    }
    if (!mounted) return;
    mostrarMensaje(context, 'Pago registrado · recibo ${pago.folio}${_reciboWa ? ' · enviado por WhatsApp' : ''}');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(pacienteProvider(widget.pacienteId));
    final cuenta = ref.watch(cuentaPacienteProvider(widget.pacienteId));
    final cargos = ref.watch(cobrosProvider).cargos.where((c) => c.pacienteId == widget.pacienteId && !c.cancelado).toList()
      ..sort((a, b) => b.fecha.compareTo(a.fecha));
    final valor = _valor;
    final recibido = double.tryParse(_recibido.text) ?? 0;
    final cambio = recibido - valor;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Registrar pago'),
            Text(p?.nombreCompleto ?? '', style: const TextStyle(fontSize: 13, color: AppColores.tenue, fontWeight: FontWeight.w400)),
          ],
        ),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => context.pop()),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
        children: [
          Tarjeta(
            child: Column(children: [
              FilaDato('Tratamientos', moneda(cuenta.cargos)),
              FilaDato('Pagado', moneda(cuenta.pagos)),
              const Divider(height: 18),
              Row(children: [
                const Expanded(child: Text('Saldo', style: TextStyle(fontWeight: FontWeight.w700))),
                Text(moneda(cuenta.saldo), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColores.acento)),
              ]),
            ]),
          ),
          if (cargos.isNotEmpty) ...[
            const TituloSeccion('Últimos cargos'),
            Tarjeta(
              child: Column(children: [
                for (final c in cargos.take(4)) FilaDato(c.concepto, moneda(c.importe)),
              ]),
            ),
          ],
          const TituloSeccion('Monto a pagar'),
          TextField(
            controller: _monto,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            decoration: const InputDecoration(prefixText: '\$ '),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            if (cuenta.saldo > 0)
              ActionChip(label: const Text('Saldo total'), onPressed: () => setState(() => _monto.text = cuenta.saldo.toStringAsFixed(2))),
            for (final v in const [500.0, 1000.0, 2000.0])
              ActionChip(label: Text(moneda(v)), onPressed: () => setState(() => _monto.text = v.toStringAsFixed(2))),
          ]),
          const TituloSeccion('Método de pago'),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final m in MetodoPago.values)
              ChoiceChip(
                label: Text(m.etiqueta),
                selected: _metodo == m,
                showCheckmark: false,
                labelStyle: TextStyle(color: _metodo == m ? Colors.white : AppColores.texto),
                onSelected: (_) => setState(() => _metodo = m),
              ),
          ]),
          const SizedBox(height: 10),
          if (_metodo == MetodoPago.efectivo) ...[
            TextField(
              controller: _recibido,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: const InputDecoration(labelText: 'Efectivo recibido (opcional)', prefixText: '\$ '),
              onChanged: (_) => setState(() {}),
            ),
            if (recibido > 0)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  cambio >= 0 ? 'Cambio: ${moneda(cambio)}' : 'Faltan ${moneda(-cambio)}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: cambio >= 0 ? AppColores.exito : AppColores.peligro),
                ),
              ),
          ] else
            TextField(
              controller: _referencia,
              decoration: InputDecoration(
                labelText: _metodo == MetodoPago.transferencia ? 'Referencia o rastreo' : 'Número de autorización',
              ),
            ),
          const SizedBox(height: 12),
          Tarjeta(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              value: _reciboWa,
              onChanged: p != null && p.puedeRecibirWhatsapp ? (v) => setState(() => _reciboWa = v) : null,
              title: const Text('Enviar recibo por WhatsApp', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(p?.puedeRecibirWhatsapp ?? false ? telefono(p!.telefonoNotificaciones) : 'Sin consentimiento de WhatsApp',
                  style: const TextStyle(fontSize: 12)),
            ),
          ),
          if (valor > 0) ...[
            const SizedBox(height: 10),
            Text('Saldo después del pago: ${moneda(cuenta.saldo - valor)}',
                style: const TextStyle(color: AppColores.tenue), textAlign: TextAlign.center),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(onPressed: valor > 0 ? _cobrar : null, child: Text('Cobrar ${moneda(valor)}')),
        ),
      ),
    );
  }
}
