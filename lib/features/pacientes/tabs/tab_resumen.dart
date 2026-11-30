import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/acciones.dart';
import '../../../core/utils/formato.dart';
import '../../../core/widgets/comunes.dart';
import '../../../data/models/catalogo.dart';
import '../../../data/models/expediente.dart';
import '../../../state/base_providers.dart';
import '../../../state/citas_provider.dart';
import '../../../state/cobros_provider.dart';
import '../../../state/expediente_provider.dart';
import '../../../state/pacientes_provider.dart';
import '../../agenda/agenda_screen.dart';
import '../../agenda/cita_detalle_sheet.dart';

class TabResumen extends ConsumerWidget {
  const TabResumen({super.key, required this.pacienteId});
  final String pacienteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(pacienteProvider(pacienteId));
    if (p == null) return const SizedBox.shrink();
    final sesion = ref.watch(sesionProvider);
    final cat = ref.watch(catalogoProvider);
    final proxima = ref.watch(proximaCitaProvider(pacienteId));
    final historial = ref.watch(citasPacienteProvider(pacienteId));
    final planes = ref.watch(planesPacienteProvider(pacienteId));
    final cuenta = ref.watch(cuentaPacienteProvider(pacienteId));
    final plan = planes.isEmpty ? null : planes.first;
    final puedeCobrar = sesion?.puede(Permiso.cobroRegistrar) ?? false;
    final clinico = sesion?.puede(Permiso.expedienteEditar) ?? false;
    final puedeAgendar = sesion?.puede(Permiso.agendaGestionar) ?? false;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Tarjeta(
          onTap: proxima == null ? null : () => mostrarDetalleCita(context, proxima.id),
          child: Row(
            children: [
              const Icon(Icons.event_outlined, color: AppColores.primario),
              const SizedBox(width: 12),
              Expanded(
                child: proxima == null
                    ? const Text('Sin cita próxima', style: TextStyle(color: AppColores.tenue))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Próxima cita', style: TextStyle(fontSize: 12, color: AppColores.tenue)),
                          Text('${fechaRelativa(proxima.inicio)} · ${hora(proxima.inicio)}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          Text(
                            '${cat.tratamiento(proxima.tratamientoId)?.nombre ?? proxima.motivo ?? 'Consulta'} · ${cat.doctor(proxima.doctorId)?.nombreCorto ?? ''}',
                            style: const TextStyle(fontSize: 12.5, color: AppColores.tenue),
                          ),
                        ],
                      ),
              ),
              if (proxima != null) EtiquetaEstadoCita(proxima),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (plan != null) ...[
          Tarjeta(
            onTap: () {
              // Con pestañas clínicas el plan es la 4.ª; sin ellas, la 2.ª.
              final tabs = DefaultTabController.of(context);
              tabs.animateTo(tabs.length == 6 ? 3 : 1);
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Expanded(child: Text('Plan de tratamiento', style: TextStyle(fontWeight: FontWeight.w700))),
                  Text('${plan.realizadas} de ${plan.vigentes}', style: const TextStyle(color: AppColores.tenue, fontSize: 13)),
                ]),
                const SizedBox(height: 10),
                BarraNivel(valor: plan.avance),
                const SizedBox(height: 6),
                Text('Total ${moneda(plan.total)} · ${plan.estado.etiqueta.toLowerCase()}',
                    style: const TextStyle(fontSize: 12.5, color: AppColores.tenue)),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        Tarjeta(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Saldo pendiente', style: TextStyle(fontSize: 12, color: AppColores.tenue)),
                    Text(moneda(cuenta.saldo),
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: cuenta.saldo > 0 ? AppColores.acento : AppColores.exito)),
                  ],
                ),
              ),
              if (puedeCobrar && cuenta.saldo > 0)
                FilledButton(
                  onPressed: () => context.push('/paciente/$pacienteId/pago'),
                  child: const Text('Registrar pago'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (puedeAgendar)
              ActionChip(
                avatar: const Icon(Icons.event_available, size: 18),
                label: const Text('Nueva cita'),
                onPressed: () => context.push('/cita/nueva?paciente=$pacienteId'),
              ),
            if (clinico)
              ActionChip(
                avatar: const Icon(Icons.note_add_outlined, size: 18),
                label: const Text('Nueva nota'),
                onPressed: () => context.push('/paciente/$pacienteId/nota'),
              ),
            if (p.telefonoNotificaciones != null)
              ActionChip(
                avatar: const Icon(Icons.chat_outlined, size: 18, color: AppColores.whatsapp),
                label: const Text('WhatsApp'),
                onPressed: () => abrirWhatsapp(context, p.telefonoNotificaciones!),
              ),
          ],
        ),
        const TituloSeccion('Datos'),
        Tarjeta(
          child: Column(
            children: [
              FilaDato('Correo', p.correo ?? '—'),
              FilaDato('Doctor tratante', cat.doctor(p.doctorTratanteId)?.nombre ?? '—'),
              FilaDato('WhatsApp', p.puedeRecibirWhatsapp ? 'Con consentimiento' : 'Sin consentimiento',
                  colorValor: p.puedeRecibirWhatsapp ? AppColores.exito : AppColores.peligro),
              FilaDato('Recordatorios de revisión', p.optInMarketing ? 'Sí' : 'No'),
              FilaDato('Paciente desde', fechaCorta(p.creadoEn)),
              if (p.notas != null) FilaDato('Notas', p.notas!),
            ],
          ),
        ),
        TituloSeccion('Citas (${historial.length})'),
        if (historial.isEmpty) const Text('Sin citas registradas', style: TextStyle(color: AppColores.tenue)),
        for (final c in historial.take(10))
          Padding(padding: const EdgeInsets.only(bottom: 8), child: TarjetaCita(cita: c, mostrarFecha: true)),
      ],
    );
  }
}
