import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/expediente.dart';
import '../../state/base_providers.dart';
import '../../state/expediente_provider.dart';
import '../../state/pacientes_provider.dart';

/// Plantillas para acelerar el registro (se configurarán por consultorio).
const _plantillas = <String, ({String s, String o, String a, String p})>{
  'Limpieza': (
    s: 'Acude a limpieza de rutina. Sin molestias.',
    o: 'Placa y cálculo supragingival moderado. Encías con inflamación leve.',
    a: 'Gingivitis asociada a placa.',
    p: 'Profilaxis y pulido. Técnica de cepillado e hilo dental. Control en 6 meses.',
  ),
  'Resina': (
    s: 'Sensibilidad al frío en la pieza.',
    o: 'Caries de esmalte y dentina, sin afectación pulpar.',
    a: 'Caries dental.',
    p: 'Anestesia local, aislamiento, remoción de caries y restauración con resina. Indicaciones postoperatorias.',
  ),
  'Endodoncia': (
    s: 'Dolor espontáneo y a la masticación.',
    o: 'Caries profunda. Prueba de frío positiva prolongada. Radiografía periapical sin lesión apical.',
    a: 'Pulpitis irreversible.',
    p: 'Acceso, conductometría, instrumentación y medicación intraconducto. Próxima sesión: obturación.',
  ),
  'Urgencia': (
    s: 'Dolor agudo de inicio reciente.',
    o: '',
    a: '',
    p: 'Manejo del dolor y valoración. Se agenda tratamiento definitivo.',
  ),
};

class NotaEvolucionScreen extends ConsumerStatefulWidget {
  const NotaEvolucionScreen({super.key, required this.pacienteId, this.notaId, this.adendaDe, this.citaId});
  final String pacienteId;
  final String? notaId;
  final String? adendaDe;
  final String? citaId;

  @override
  ConsumerState<NotaEvolucionScreen> createState() => _NotaEvolucionScreenState();
}

class _NotaEvolucionScreenState extends ConsumerState<NotaEvolucionScreen> {
  final _s = TextEditingController();
  final _o = TextEditingController();
  final _a = TextEditingController();
  final _p = TextEditingController();
  NotaEvolucion? _existente;
  NotaEvolucion? _padre;

  @override
  void initState() {
    super.initState();
    for (final n in ref.read(notasProvider)) {
      if (n.id == widget.notaId) _existente = n;
      if (n.id == widget.adendaDe) _padre = n;
    }
    final e = _existente;
    if (e != null) {
      _s.text = e.subjetivo;
      _o.text = e.objetivo;
      _a.text = e.analisis;
      _p.text = e.plan;
    }
  }

  @override
  void dispose() {
    for (final c in [_s, _o, _a, _p]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _vacia => [_s, _o, _a, _p].every((c) => c.text.trim().isEmpty);

  Future<void> _guardar({required bool firmar}) async {
    if (_vacia) {
      mostrarMensaje(context, 'Escribe al menos una sección de la nota', error: true);
      return;
    }
    if (firmar) {
      final ok = await confirmar(
        context,
        titulo: 'Firmar nota',
        mensaje: 'Una vez firmada, la nota no podrá modificarse; solo se le podrán agregar adendas (NOM-004).',
        aceptar: 'Firmar',
      );
      if (!ok) return;
    }
    final sesion = ref.read(sesionProvider);
    final doctorId = sesion?.usuario.doctorId ?? _existente?.doctorId ?? _padre?.doctorId;
    if (doctorId == null) {
      if (mounted) mostrarMensaje(context, 'Solo un doctor puede registrar notas de evolución', error: true);
      return;
    }
    try {
      ref.read(notasProvider.notifier).guardar(
            id: _existente?.id,
            pacienteId: widget.pacienteId,
            doctorId: doctorId,
            citaId: widget.citaId ?? _existente?.citaId,
            subjetivo: _s.text,
            objetivo: _o.text,
            analisis: _a.text,
            plan: _p.text,
            firmar: firmar,
            notaPadreId: _padre?.id,
          );
      if (!mounted) return;
      mostrarMensaje(context, firmar ? 'Nota firmada' : 'Borrador guardado');
      context.pop();
    } on ErrorExpediente catch (e) {
      if (mounted) mostrarMensaje(context, e.mensaje, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(pacienteProvider(widget.pacienteId));
    final esAdenda = _padre != null;

    Widget campo(String letra, String titulo, TextEditingController c, String ayuda) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
            controller: c,
            minLines: 2,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: '$letra · $titulo',
              hintText: ayuda,
              alignLabelWithHint: true,
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(esAdenda ? 'Adenda' : (_existente == null ? 'Nota de evolución' : 'Editar borrador')),
            Text(p?.nombreCompleto ?? '', style: const TextStyle(fontSize: 13, color: AppColores.tenue, fontWeight: FontWeight.w400)),
          ],
        ),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => context.pop()),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
        children: [
          if (p != null && p.alertas.isNotEmpty) ...[
            BannerAlerta(p.alertas.map((a) => a.texto).join(' · ')),
            const SizedBox(height: 10),
          ],
          if (esAdenda)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Tarjeta(
                color: AppColores.gris,
                child: Text('Adenda a la nota del ${fechaCorta(_padre!.creadaEn)}: ${_padre!.resumen}',
                    style: const TextStyle(fontSize: 13, color: AppColores.tenue)),
              ),
            ),
          if (!esAdenda && _existente == null) ...[
            const Text('Usar plantilla', style: TextStyle(fontSize: 12.5, color: AppColores.tenue)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final e in _plantillas.entries)
                  ActionChip(
                    label: Text(e.key),
                    onPressed: () => setState(() {
                      _s.text = e.value.s;
                      _o.text = e.value.o;
                      _a.text = e.value.a;
                      _p.text = e.value.p;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          campo('S', 'Subjetivo', _s, 'Lo que refiere el paciente'),
          campo('O', 'Objetivo', _o, 'Exploración, pruebas, radiografías'),
          campo('A', 'Análisis', _a, 'Diagnóstico'),
          campo('P', 'Plan', _p, 'Tratamiento realizado e indicaciones'),
          Text(
            'Fecha: ${fechaLarga(DateTime.now())} · ${hora(DateTime.now())}',
            style: const TextStyle(fontSize: 12, color: AppColores.tenue),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: () => _guardar(firmar: false), child: const Text('Guardar borrador'))),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _guardar(firmar: true),
                  icon: const Icon(Icons.lock_outline, size: 18),
                  label: const Text('Firmar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
