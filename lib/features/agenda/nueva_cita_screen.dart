import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/catalogo.dart';
import '../../data/models/cita.dart';
import '../../data/models/paciente.dart';
import '../../state/base_providers.dart';
import '../../state/citas_provider.dart';
import '../../state/pacientes_provider.dart';

class NuevaCitaScreen extends ConsumerStatefulWidget {
  const NuevaCitaScreen({super.key, this.pacienteId, this.reagendarId});
  final String? pacienteId;
  final String? reagendarId;

  @override
  ConsumerState<NuevaCitaScreen> createState() => _NuevaCitaScreenState();
}

class _NuevaCitaScreenState extends ConsumerState<NuevaCitaScreen> {
  Paciente? _paciente;
  Tratamiento? _tratamiento;
  Doctor? _doctor;
  Sillon? _sillon;
  int _duracion = 30;
  DateTime _fecha = soloFecha(DateTime.now());
  DateTime? _hora;
  bool _confirmacionWa = true;
  bool _avisarDoctor = true;
  final _notas = TextEditingController();
  Cita? _original;

  bool get _reagendando => _original != null;

  @override
  void initState() {
    super.initState();
    final cat = ref.read(catalogoProvider);
    final sesion = ref.read(sesionProvider);
    _paciente = ref.read(pacientesProvider.notifier).porId(widget.pacienteId);
    _doctor = cat.doctor(sesion?.usuario.doctorId) ?? (cat.doctores.isNotEmpty ? cat.doctores.first : null);

    final original = ref.read(citasProvider.notifier).porId(widget.reagendarId);
    if (original != null) {
      _original = original;
      _paciente = ref.read(pacientesProvider.notifier).porId(original.pacienteId);
      _tratamiento = cat.tratamiento(original.tratamientoId);
      _doctor = cat.doctor(original.doctorId) ?? _doctor;
      _sillon = cat.sillon(original.sillonId);
      _duracion = original.duracion.inMinutes;
      _fecha = soloFecha(original.inicio).isBefore(_fecha) ? _fecha : soloFecha(original.inicio);
    }
    if (_paciente != null && !_paciente!.puedeRecibirWhatsapp) _confirmacionWa = false;
  }

  @override
  void dispose() {
    _notas.dispose();
    super.dispose();
  }

  Future<void> _elegirPaciente() async {
    final lista = ref.read(pacientesProvider.notifier).buscar('');
    final p = await mostrarSelector<Paciente>(
      context,
      titulo: 'Paciente',
      opciones: lista,
      etiqueta: (p) => p.nombreCompleto,
      subtitulo: (p) => 'Exp. ${p.expediente} · ${telefono(p.telefonoNotificaciones)}',
      icono: (p) => Avatar(p.iniciales, tamano: 36),
      accionExtra: TextButton.icon(
        onPressed: () async {
          final nav = Navigator.of(context);
          final nuevo = await context.push<Paciente>('/paciente/nuevo');
          if (nuevo != null) nav.pop(nuevo);
        },
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Nuevo'),
      ),
    );
    if (p != null) {
      setState(() {
        _paciente = p;
        _confirmacionWa = p.puedeRecibirWhatsapp;
      });
    }
  }

  Future<void> _elegirTratamiento() async {
    final t = await mostrarSelector<Tratamiento>(
      context,
      titulo: 'Tratamiento o motivo',
      opciones: ref.read(tratamientosProvider),
      etiqueta: (t) => t.nombre,
      subtitulo: (t) => '${t.categoria} · ${t.duracionMin} min · ${moneda(t.precio)}',
    );
    if (t != null) {
      setState(() {
        _tratamiento = t;
        _duracion = t.duracionMin;
        _hora = null;
      });
    }
  }

  void _guardar() {
    final p = _paciente, d = _doctor, h = _hora;
    if (p == null || d == null || h == null) {
      mostrarMensaje(context, 'Elige paciente, doctor y horario', error: true);
      return;
    }
    final notifier = ref.read(citasProvider.notifier);
    try {
      if (_reagendando) {
        notifier.reagendar(_original!.id, inicio: h, doctorId: d.id, sillonId: _sillon?.id);
        mostrarMensaje(context, 'Cita reagendada para ${fechaRelativa(h).toLowerCase()} a las ${hora(h)} · aviso enviado');
      } else {
        notifier.crear(
          pacienteId: p.id,
          doctorId: d.id,
          sillonId: _sillon?.id,
          tratamientoId: _tratamiento?.id,
          motivo: _tratamiento == null ? 'Consulta' : null,
          inicio: h,
          duracionMin: _duracion,
          enviarConfirmacion: _confirmacionWa,
          notas: _notas.text.trim().isEmpty ? null : _notas.text.trim(),
        );
        mostrarMensaje(
          context,
          'Cita agendada para ${fechaRelativa(h).toLowerCase()} a las ${hora(h)}'
          '${_confirmacionWa ? ' · confirmación enviada por WhatsApp' : ''}',
        );
      }
      context.pop();
    } on ErrorAgenda catch (e) {
      mostrarMensaje(context, e.mensaje, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cat = ref.watch(catalogoProvider);
    final citas = ref.watch(citasProvider);
    final hoy = soloFecha(DateTime.now());
    final d = _doctor;
    final horarios = d == null
        ? const <DateTime>[]
        : horariosDisponibles(
            doctor: d,
            fecha: _fecha,
            duracionMin: _duracion,
            citas: citas,
            sillonId: _sillon?.id,
            ignorarCitaId: _original?.id,
          );
    final p = _paciente;

    return Scaffold(
      appBar: AppBar(
        title: Text(_reagendando ? 'Reagendar cita' : 'Nueva cita'),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => context.pop()),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
        children: [
          if (_reagendando)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: BannerAlerta(
                'Cita original: ${fechaLarga(_original!.inicio)} a las ${hora(_original!.inicio)}',
                icono: Icons.event_repeat,
                color: AppColores.azul,
                fondo: AppColores.azulClaro,
              ),
            ),
          CampoSelector(
            etiqueta: 'Paciente',
            valor: p?.nombreCompleto,
            placeholder: 'Buscar o registrar paciente',
            icono: Icons.person_outline,
            onTap: () {
              if (!_reagendando) _elegirPaciente();
            },
          ),
          if (p != null && p.alertas.isNotEmpty) ...[
            const SizedBox(height: 8),
            BannerAlerta(p.alertas.map((a) => a.texto).join(' · ')),
          ],
          const SizedBox(height: 10),
          CampoSelector(
            etiqueta: 'Tratamiento o motivo',
            valor: _tratamiento == null ? null : '${_tratamiento!.nombre} · ${_tratamiento!.duracionMin} min',
            placeholder: 'Consulta general',
            icono: Icons.medical_services_outlined,
            onTap: _elegirTratamiento,
          ),
          const TituloSeccion('Doctor'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final doc in cat.doctores)
                ChoiceChip(
                  label: Text(doc.nombreCorto),
                  selected: _doctor?.id == doc.id,
                  showCheckmark: false,
                  avatar: CircleAvatar(backgroundColor: Color(doc.color), radius: 5),
                  labelStyle: TextStyle(color: _doctor?.id == doc.id ? Colors.white : AppColores.texto),
                  onSelected: (_) => setState(() {
                    _doctor = doc;
                    _hora = null;
                  }),
                ),
            ],
          ),
          const TituloSeccion('Sillón'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: const Text('Cualquiera'),
                selected: _sillon == null,
                showCheckmark: false,
                labelStyle: TextStyle(color: _sillon == null ? Colors.white : AppColores.texto),
                onSelected: (_) => setState(() => _sillon = null),
              ),
              for (final s in cat.sillones)
                ChoiceChip(
                  label: Text(s.nombre),
                  selected: _sillon?.id == s.id,
                  showCheckmark: false,
                  labelStyle: TextStyle(color: _sillon?.id == s.id ? Colors.white : AppColores.texto),
                  onSelected: (_) => setState(() {
                    _sillon = s;
                    _hora = null;
                  }),
                ),
            ],
          ),
          const TituloSeccion('Duración'),
          SegmentedButton<int>(
            segments: [
              for (final m in {15, 30, 45, 60, 90, _duracion}.toList()..sort())
                ButtonSegment(value: m, label: Text('$m min', style: const TextStyle(fontSize: 12))),
            ],
            selected: {_duracion},
            showSelectedIcon: false,
            onSelectionChanged: (v) => setState(() {
              _duracion = v.first;
              _hora = null;
            }),
          ),
          TituloSeccion('Fecha · ${mesAnio(_fecha)}'),
          SizedBox(
            height: 62,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 30,
              itemBuilder: (context, i) {
                final f = hoy.add(Duration(days: i));
                final sel = mismoDia(f, _fecha);
                final atiende = (d?.horario[f.weekday] ?? const []).isNotEmpty;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() {
                      _fecha = f;
                      _hora = null;
                    }),
                    child: Container(
                      width: 54,
                      decoration: BoxDecoration(
                        color: sel ? AppColores.primario : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: sel ? AppColores.primario : AppColores.borde),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(i == 0 ? 'Hoy' : diaCorto(f).split(' ').first,
                              style: TextStyle(fontSize: 11, color: sel ? Colors.white70 : AppColores.tenue)),
                          Text('${f.day}',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: sel ? Colors.white : (atiende ? AppColores.texto : AppColores.borde),
                              )),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const TituloSeccion('Horarios disponibles'),
          if (d == null)
            const Text('Elige un doctor', style: TextStyle(color: AppColores.tenue))
          else if (horarios.isEmpty)
            Tarjeta(
              child: Row(children: [
                const Icon(Icons.event_busy, color: AppColores.tenue),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    (d.horario[_fecha.weekday] ?? const []).isEmpty
                        ? '${d.nombreCorto} no atiende este día'
                        : 'No hay espacios de $_duracion min. Prueba otro día, doctor o sillón.',
                    style: const TextStyle(color: AppColores.tenue),
                  ),
                ),
              ]),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final h in horarios)
                  ChoiceChip(
                    label: SizedBox(width: 48, child: Text(hora(h), textAlign: TextAlign.center)),
                    selected: _hora == h,
                    showCheckmark: false,
                    labelStyle: TextStyle(color: _hora == h ? Colors.white : AppColores.texto, fontWeight: FontWeight.w600),
                    onSelected: (_) => setState(() => _hora = h),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          if (!_reagendando) ...[
            Tarjeta(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    value: _confirmacionWa,
                    onChanged: p != null && p.puedeRecibirWhatsapp ? (v) => setState(() => _confirmacionWa = v) : null,
                    title: const Text('Confirmación por WhatsApp', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      p == null || p.puedeRecibirWhatsapp
                          ? 'Se envía al guardar y recordatorio 24 h antes'
                          : 'El paciente no tiene consentimiento de WhatsApp',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    value: _avisarDoctor,
                    onChanged: (v) => setState(() => _avisarDoctor = v),
                    title: const Text('Avisar al doctor', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(d == null ? '' : 'Por ${d.canalAvisos.etiqueta.toLowerCase()}', style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notas,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Notas para recepción (no clínicas)'),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: p != null && _hora != null ? _guardar : null,
            child: Text(_hora == null
                ? 'Elige un horario'
                : '${_reagendando ? 'Reagendar' : 'Agendar'} · ${diaCorto(_hora!)}, ${hora(_hora!)}'),
          ),
        ),
      ),
    );
  }
}
