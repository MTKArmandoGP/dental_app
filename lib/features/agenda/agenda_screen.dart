import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/acciones.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/catalogo.dart';
import '../../data/models/cita.dart';
import '../../state/base_providers.dart';
import '../../state/citas_provider.dart';
import '../../state/pacientes_provider.dart';
import 'cita_detalle_sheet.dart';

/// Filtro de la agenda: todos, un doctor o un sillón.
typedef FiltroAgenda = ({String? doctorId, String? sillonId});

class AgendaScreen extends ConsumerStatefulWidget {
  const AgendaScreen({super.key});

  @override
  ConsumerState<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends ConsumerState<AgendaScreen> {
  DateTime _dia = soloFecha(DateTime.now());
  FiltroAgenda _filtro = (doctorId: null, sillonId: null);
  final _scrollDias = ScrollController();
  static const _diasAtras = 7;

  @override
  void initState() {
    super.initState();
    // Un doctor sin permiso de ver todas las agendas ve solo la suya.
    final sesion = ref.read(sesionProvider);
    if (sesion != null && sesion.usuario.rol == Rol.doctor && sesion.usuario.doctorId != null) {
      _filtro = (doctorId: sesion.usuario.doctorId, sillonId: null);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollDias.hasClients) _scrollDias.jumpTo((_diasAtras - 1) * 62.0);
    });
  }

  @override
  void dispose() {
    _scrollDias.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sesion = ref.watch(sesionProvider);
    final cat = ref.watch(catalogoProvider);
    final todas = ref.watch(citasDelDiaProvider(_dia));
    final citas = todas
        .where((c) =>
            (_filtro.doctorId == null || c.doctorId == _filtro.doctorId) &&
            (_filtro.sillonId == null || c.sillonId == _filtro.sillonId))
        .toList();
    final vigentes = citas.where((c) => c.estado != EstadoCita.reagendada).toList();
    const confirmadosEstados = {EstadoCita.confirmada, EstadoCita.enSala, EstadoCita.enConsulta, EstadoCita.atendida};
    final confirmadasWa = vigentes.where((c) => confirmadosEstados.contains(c.estado)).length;
    final todasLasCitas = ref.watch(citasProvider);
    final pendientes = vigentes.where((c) => c.estado == EstadoCita.agendada).length;
    final canceladas = vigentes.where((c) => c.estado == EstadoCita.cancelada).length;
    final hoy = soloFecha(DateTime.now());

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 12, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(fechaLarga(_dia), style: const TextStyle(color: AppColores.tenue, fontSize: 13)),
                        Text(mismoDia(_dia, hoy) ? 'Agenda de hoy' : 'Agenda',
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  if (!mismoDia(_dia, hoy))
                    TextButton(onPressed: () => setState(() => _dia = hoy), child: const Text('Hoy')),
                  IconButton(
                    tooltip: 'Elegir fecha',
                    icon: const Icon(Icons.calendar_month_outlined),
                    onPressed: () async {
                      final f = await showDatePicker(
                        context: context,
                        initialDate: _dia,
                        firstDate: hoy.subtract(const Duration(days: 365)),
                        lastDate: hoy.add(const Duration(days: 365)),
                      );
                      if (f != null) setState(() => _dia = soloFecha(f));
                    },
                  ),
                  GestureDetector(
                    onTap: () => context.go('/mas'),
                    child: Avatar(_iniciales(sesion?.usuario.nombre ?? ''), tamano: 38),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 64,
              child: ListView.builder(
                controller: _scrollDias,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: 30,
                itemBuilder: (context, i) {
                  final d = hoy.add(Duration(days: i - _diasAtras));
                  final sel = mismoDia(d, _dia);
                  final n = todasLasCitas.where((c) => mismoDia(c.inicio, d) && c.estado.ocupaHorario).length;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _dia = d),
                      child: Container(
                        width: 56,
                        decoration: BoxDecoration(
                          color: sel ? AppColores.primario : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: sel ? AppColores.primario : AppColores.borde),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(diaCorto(d).split(' ').first,
                                style: TextStyle(fontSize: 11, color: sel ? Colors.white70 : AppColores.tenue)),
                            Text('${d.day}',
                                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: sel ? Colors.white : AppColores.texto)),
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: n == 0 ? Colors.transparent : (sel ? Colors.white : AppColores.primario),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                children: [
                  _chip('Todos', _filtro.doctorId == null && _filtro.sillonId == null, () => (doctorId: null, sillonId: null)),
                  for (final d in cat.doctores) _chip(d.nombreCorto, _filtro.doctorId == d.id, () => (doctorId: d.id, sillonId: null)),
                  for (final s in cat.sillones) _chip(s.nombre, _filtro.sillonId == s.id, () => (doctorId: null, sillonId: s.id)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  if (vigentes.isNotEmpty)
                    Tarjeta(
                      color: AppColores.primarioClaro,
                      colorBorde: const Color(0xFFC4E3E6),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Text.rich(TextSpan(children: [
                        TextSpan(text: '${vigentes.length} citas', style: const TextStyle(fontWeight: FontWeight.w700)),
                        TextSpan(text: ' · $confirmadasWa confirmadas · $pendientes pendientes · $canceladas canceladas'),
                      ]), style: const TextStyle(fontSize: 13)),
                    ),
                  const SizedBox(height: 10),
                  if (citas.isEmpty)
                    Vacio(
                      icono: Icons.event_available,
                      mensaje: 'No hay citas para este día',
                      accion: (sesion?.puede(Permiso.agendaGestionar) ?? false)
                          ? FilledButton.icon(
                              onPressed: () => context.push('/cita/nueva'),
                              icon: const Icon(Icons.add),
                              label: const Text('Agendar cita'),
                            )
                          : null,
                    ),
                  for (final c in citas) Padding(padding: const EdgeInsets.only(bottom: 10), child: TarjetaCita(cita: c)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String texto, bool seleccionado, FiltroAgenda Function() nuevo) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: ChoiceChip(
          label: Text(texto),
          selected: seleccionado,
          showCheckmark: false,
          labelStyle: TextStyle(color: seleccionado ? Colors.white : AppColores.texto, fontSize: 13),
          onSelected: (_) => setState(() => _filtro = nuevo()),
        ),
      );

  static String _iniciales(String nombre) {
    final p = nombre.replaceAll(RegExp(r'^(Dra?\.|Dr\.)\s*'), '').split(' ').where((e) => e.isNotEmpty).toList();
    if (p.isEmpty) return '';
    return (p.first[0] + (p.length > 1 ? p[1][0] : '')).toUpperCase();
  }
}

class TarjetaCita extends ConsumerWidget {
  const TarjetaCita({super.key, required this.cita, this.mostrarFecha = false});
  final Cita cita;
  final bool mostrarFecha;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cat = ref.watch(catalogoProvider);
    final p = ref.watch(pacienteProvider(cita.pacienteId));
    final d = cat.doctor(cita.doctorId);
    final t = cat.tratamiento(cita.tratamientoId);
    final s = cat.sillon(cita.sillonId);
    final apagada = cita.estado == EstadoCita.cancelada || cita.estado == EstadoCita.reagendada || cita.estado == EstadoCita.noAsistio;
    final colorBarra = apagada ? AppColores.peligro : coloresEstadoCita(cita.estado, sinRespuesta: cita.sinRespuesta).color;

    return Tarjeta(
      onTap: () => mostrarDetalleCita(context, cita.id),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 50,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (mostrarFecha) Text(fechaRelativa(cita.inicio), style: const TextStyle(fontSize: 11, color: AppColores.tenue)),
                  Text(hora(cita.inicio), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColores.oscuro)),
                ],
              ),
            ),
            Container(width: 4, margin: const EdgeInsets.only(right: 12), decoration: BoxDecoration(color: colorBarra, borderRadius: BorderRadius.circular(4))),
            Expanded(
              child: Opacity(
                opacity: apagada ? 0.65 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(p?.nombreCompleto ?? 'Paciente',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        ),
                        if (p != null && p.alertas.isNotEmpty)
                          const Padding(padding: EdgeInsets.only(right: 4), child: Icon(Icons.warning_amber_rounded, color: AppColores.peligro, size: 18)),
                        if (cita.origen == OrigenCita.whatsapp)
                          const Padding(padding: EdgeInsets.only(right: 4), child: Icon(Icons.chat_outlined, color: AppColores.azul, size: 16)),
                        EtiquetaEstadoCita(cita),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [t?.nombre ?? cita.motivo ?? 'Consulta', d?.nombreCorto, s?.nombre].whereType<String>().join(' · '),
                      style: const TextStyle(fontSize: 12.5, color: AppColores.tenue),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (cita.estado == EstadoCita.cancelada && cita.motivoCancelacion != null)
                      Text('Motivo: ${cita.motivoCancelacion}', style: const TextStyle(fontSize: 12, color: AppColores.tenue)),
                    if (cita.sinRespuesta && p != null) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 14,
                        children: [
                          _Enlace('Reenviar recordatorio', () {
                            try {
                              ref.read(citasProvider.notifier).reenviarRecordatorio(cita.id);
                              mostrarMensaje(context, 'Recordatorio reenviado por WhatsApp');
                            } on ErrorAgenda catch (e) {
                              mostrarMensaje(context, e.mensaje, error: true);
                            }
                          }),
                          if (p.telefonoNotificaciones != null) _Enlace('Llamar', () => llamar(context, p.telefonoNotificaciones!)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Enlace extends StatelessWidget {
  const _Enlace(this.texto, this.onTap);
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Text(texto, style: const TextStyle(color: AppColores.primario, fontWeight: FontWeight.w600, fontSize: 12.5)),
        ),
      );
}
