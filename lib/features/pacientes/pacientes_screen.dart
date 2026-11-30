import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/catalogo.dart';
import '../../data/models/paciente.dart';
import '../../state/base_providers.dart';
import '../../state/citas_provider.dart';
import '../../state/cobros_provider.dart';
import '../../state/pacientes_provider.dart';

enum _FiltroPacientes { todos, conSaldo, conAlertas, prospectos, sinWhatsapp }

class PacientesScreen extends ConsumerStatefulWidget {
  const PacientesScreen({super.key});

  @override
  ConsumerState<PacientesScreen> createState() => _PacientesScreenState();
}

class _PacientesScreenState extends ConsumerState<PacientesScreen> {
  String _q = '';
  _FiltroPacientes _filtro = _FiltroPacientes.todos;

  @override
  Widget build(BuildContext context) {
    ref.watch(pacientesProvider);
    ref.watch(cobrosProvider);
    final puedeCrear = ref.watch(sesionProvider)?.puede(Permiso.pacienteGestionar) ?? false;
    final base = ref.read(pacientesProvider.notifier).buscar(_q);
    final lista = base.where((p) {
      return switch (_filtro) {
        _FiltroPacientes.todos => true,
        _FiltroPacientes.conSaldo => ref.read(cuentaPacienteProvider(p.id)).saldo > 0,
        _FiltroPacientes.conAlertas => p.alertas.isNotEmpty,
        _FiltroPacientes.prospectos => p.estado == EstadoPaciente.prospecto,
        _FiltroPacientes.sinWhatsapp => !p.puedeRecibirWhatsapp,
      };
    }).toList();

    const etiquetas = {
      _FiltroPacientes.todos: 'Todos',
      _FiltroPacientes.conSaldo: 'Con saldo',
      _FiltroPacientes.conAlertas: 'Con alertas',
      _FiltroPacientes.prospectos: 'Prospectos',
      _FiltroPacientes.sinWhatsapp: 'Sin WhatsApp',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Pacientes')),
      floatingActionButton: puedeCrear
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/paciente/nuevo'),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Nuevo'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Nombre, teléfono o expediente'),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              children: [
                for (final f in _FiltroPacientes.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(etiquetas[f]!),
                      selected: _filtro == f,
                      showCheckmark: false,
                      labelStyle: TextStyle(color: _filtro == f ? Colors.white : AppColores.texto),
                      onSelected: (_) => setState(() => _filtro = f),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: lista.isEmpty
                ? Vacio(
                    icono: Icons.person_search,
                    mensaje: _q.isEmpty ? 'No hay pacientes con este filtro' : 'No encontramos "$_q"',
                    accion: puedeCrear
                        ? OutlinedButton.icon(
                            onPressed: () => context.push('/paciente/nuevo'),
                            icon: const Icon(Icons.person_add_alt),
                            label: const Text('Registrar paciente'),
                          )
                        : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                    itemCount: lista.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) => _FilaPaciente(paciente: lista[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilaPaciente extends ConsumerWidget {
  const _FilaPaciente({required this.paciente});
  final Paciente paciente;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = paciente;
    final saldo = ref.watch(cuentaPacienteProvider(p.id)).saldo;
    final proxima = ref.watch(proximaCitaProvider(p.id));
    return Tarjeta(
      onTap: () => context.go('/pacientes/${p.id}'),
      child: Row(
        children: [
          Avatar(p.iniciales),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(
                    child: Text(p.nombreCompleto,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  ),
                  if (p.alertas.isNotEmpty)
                    const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.warning_amber_rounded, size: 16, color: AppColores.peligro)),
                ]),
                const SizedBox(height: 2),
                Text(
                  [
                    'Exp. ${p.expediente}',
                    if (p.edad != null) '${p.edad} años',
                    if (proxima != null) 'Próx. ${fechaRelativa(proxima.inicio).toLowerCase()} ${hora(proxima.inicio)}',
                  ].join(' · '),
                  style: const TextStyle(fontSize: 12.5, color: AppColores.tenue),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (p.estado == EstadoPaciente.prospecto)
                const Etiqueta('Prospecto', color: AppColores.azul, fondo: AppColores.azulClaro)
              else if (saldo > 0)
                Etiqueta(moneda(saldo), color: AppColores.acento, fondo: const Color(0xFFFDECEA)),
              const SizedBox(height: 4),
              Icon(Icons.chat_outlined, size: 16, color: p.puedeRecibirWhatsapp ? AppColores.whatsapp : AppColores.borde),
            ],
          ),
        ],
      ),
    );
  }
}
