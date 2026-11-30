import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formato.dart';
import '../../core/utils/ids.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/catalogo.dart';
import '../../data/models/expediente.dart';
import '../../state/base_providers.dart';
import '../../state/expediente_provider.dart';
import '../../state/pacientes_provider.dart';
import 'odontograma_widget.dart';

/// Editor del odontograma: se elige una herramienta y se toca la superficie.
class OdontogramaScreen extends ConsumerStatefulWidget {
  const OdontogramaScreen({super.key, required this.pacienteId});
  final String pacienteId;

  @override
  ConsumerState<OdontogramaScreen> createState() => _OdontogramaScreenState();
}

class _OdontogramaScreenState extends ConsumerState<OdontogramaScreen> {
  Hallazgo _herramienta = Hallazgo.caries;
  EstadoHallazgo _estado = EstadoHallazgo.existente;
  int? _pieza;
  bool _temporal = false;

  void _tocar(int pieza, Superficie superficie) {
    setState(() => _pieza = pieza);
    ref.read(odontogramaProvider.notifier).alternar(
          pacienteId: widget.pacienteId,
          pieza: pieza,
          superficie: superficie,
          hallazgo: _herramienta,
          estado: _estado,
        );
  }

  Future<void> _agregarAlPlan(int pieza) async {
    final cat = ref.read(catalogoProvider);
    final opciones = cat.tratamientos.where((t) => t.porPieza).toList();
    final t = await mostrarSelector<Tratamiento>(
      context,
      titulo: 'Agregar al plan · pieza $pieza',
      opciones: opciones,
      etiqueta: (t) => t.nombre,
      subtitulo: (t) => '${moneda(t.precio)}${t.sesiones > 1 ? ' · ${t.sesiones} sesiones' : ''}',
    );
    if (t == null || !mounted) return;
    final planes = ref.read(planesProvider.notifier);
    final sesion = ref.read(sesionProvider);
    var plan = planes.activoDe(widget.pacienteId);
    plan ??= planes.crear(widget.pacienteId, sesion?.usuario.doctorId ?? cat.doctores.first.id);
    planes.agregarPartida(
      plan.id,
      PlanPartida(
        id: nuevoId('pp'),
        tratamientoId: t.id,
        doctorId: sesion?.usuario.doctorId,
        pieza: pieza,
        // Se agrega a la última fase del plan (o a la fase 1 si es el primero)
        fase: plan.partidas.fold<int>(1, (m, p) => p.fase > m ? p.fase : m),
        precio: t.precio,
        sesionesTotales: t.sesiones,
      ),
    );
    // Lo que se planifica se marca tenue en el odontograma
    final h = _hallazgoDeTratamiento(t.clave);
    final yaMarcado = ref.read(odontogramaProvider.notifier).de(widget.pacienteId).any((r) => r.pieza == pieza && r.hallazgo == h);
    if (h != null && !yaMarcado) {
      ref.read(odontogramaProvider.notifier).alternar(
            pacienteId: widget.pacienteId,
            pieza: pieza,
            superficie: Superficie.completa,
            hallazgo: h,
            estado: EstadoHallazgo.planificado,
          );
    }
    if (mounted) mostrarMensaje(context, '${t.nombre} (pieza $pieza) agregado al plan #P-${plan.folio}');
  }

  static Hallazgo? _hallazgoDeTratamiento(String clave) => switch (clave) {
        'ENDO' || 'ENDOA' => Hallazgo.endodoncia,
        'CORZ' => Hallazgo.corona,
        'EXT' || 'EXTQ' => Hallazgo.extraccionIndicada,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(pacienteProvider(widget.pacienteId));
    final registros = ref.watch(odontogramaPacienteProvider(widget.pacienteId));
    final puedePlan = ref.watch(sesionProvider)?.puede(Permiso.planGestionar) ?? false;
    final dePieza = _pieza == null ? const <RegistroDental>[] : registros.where((r) => r.pieza == _pieza).toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Odontograma'),
            Text(p?.nombreCompleto ?? '', style: const TextStyle(fontSize: 13, color: AppColores.tenue, fontWeight: FontWeight.w400)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Listo')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Permanente')),
                    ButtonSegment(value: true, label: Text('Temporal')),
                  ],
                  selected: {_temporal},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) => setState(() {
                    _temporal = v.first;
                    _pieza = null;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Tarjeta(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
            child: Odontograma(registros: registros, seleccionada: _pieza, onTap: _tocar, temporal: _temporal, tamanoMaximo: 52),
          ),
          const TituloSeccion('Herramienta'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final h in Hallazgo.values)
                ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: Color(h.color), radius: 6),
                  label: Text(h.etiqueta),
                  selected: _herramienta == h,
                  showCheckmark: false,
                  labelStyle: TextStyle(color: _herramienta == h ? Colors.white : AppColores.texto, fontSize: 13),
                  onSelected: (_) => setState(() => _herramienta = h),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _herramienta.porSuperficie
                ? 'Toca la superficie de la pieza (oclusal, mesial, distal, vestibular o lingual).'
                : 'Afecta la pieza completa: toca cualquier parte de la pieza.',
            style: const TextStyle(fontSize: 12, color: AppColores.tenue),
          ),
          const TituloSeccion('Registrar como'),
          SegmentedButton<EstadoHallazgo>(
            segments: const [
              ButtonSegment(value: EstadoHallazgo.existente, label: Text('Existente')),
              ButtonSegment(value: EstadoHallazgo.planificado, label: Text('Planificado')),
              ButtonSegment(value: EstadoHallazgo.realizado, label: Text('Realizado')),
            ],
            selected: {_estado},
            showSelectedIcon: false,
            onSelectionChanged: (v) => setState(() => _estado = v.first),
          ),
          const SizedBox(height: 14),
          if (_pieza != null)
            Tarjeta(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text('Pieza $_pieza · ${Fdi.nombre(_pieza!)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    if (dePieza.isNotEmpty)
                      TextButton(
                        onPressed: () => ref.read(odontogramaProvider.notifier).quitarDePieza(widget.pacienteId, _pieza!),
                        child: const Text('Limpiar'),
                      ),
                  ]),
                  if (dePieza.isEmpty)
                    const Text('Sana · sin hallazgos', style: TextStyle(color: AppColores.tenue))
                  else
                    for (final r in dePieza)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Container(width: 14, height: 14, color: Color(r.hallazgo.color)),
                        minLeadingWidth: 14,
                        title: Text('${r.hallazgo.etiqueta} · ${r.superficie.nombre}'),
                        subtitle: Text('${r.estado.name} · ${fechaCorta(r.fecha)}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => ref.read(odontogramaProvider.notifier).alternar(
                                pacienteId: widget.pacienteId,
                                pieza: r.pieza,
                                superficie: r.superficie,
                                hallazgo: r.hallazgo,
                              ),
                        ),
                      ),
                  if (puedePlan) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => _agregarAlPlan(_pieza!),
                      icon: const Icon(Icons.playlist_add),
                      label: const Text('Agregar tratamiento al plan'),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 10),
          const LeyendaOdontograma(),
        ],
      ),
    );
  }
}
