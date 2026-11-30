import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formato.dart';
import '../../core/widgets/comunes.dart';
import '../../data/models/paciente.dart';
import '../../state/pacientes_provider.dart';

/// Alta y edición de paciente. Al crear, regresa el Paciente con context.pop(paciente).
class PacienteFormScreen extends ConsumerStatefulWidget {
  const PacienteFormScreen({super.key, this.pacienteId});
  final String? pacienteId;

  @override
  ConsumerState<PacienteFormScreen> createState() => _PacienteFormScreenState();
}

class _PacienteFormScreenState extends ConsumerState<PacienteFormScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _apPaterno = TextEditingController();
  final _apMaterno = TextEditingController();
  final _telefono = TextEditingController();
  final _correo = TextEditingController();
  final _respNombre = TextEditingController();
  final _respTelefono = TextEditingController();
  final _notas = TextEditingController();
  String _respParentesco = 'Madre';
  DateTime? _nacimiento;
  String? _sexo;
  List<AlertaMedica> _alertas = [];
  bool _optIn = false;
  bool _optInMarketing = false;
  Paciente? _original;

  bool get _esMenor {
    final f = _nacimiento;
    if (f == null) return false;
    final hoy = DateTime.now();
    var e = hoy.year - f.year;
    if (hoy.month < f.month || (hoy.month == f.month && hoy.day < f.day)) e--;
    return e < 18;
  }

  @override
  void initState() {
    super.initState();
    final p = ref.read(pacientesProvider.notifier).porId(widget.pacienteId);
    if (p != null) {
      _original = p;
      _nombre.text = p.nombre;
      _apPaterno.text = p.apellidoPaterno;
      _apMaterno.text = p.apellidoMaterno ?? '';
      _telefono.text = p.telefono == null ? '' : telefono(p.telefono).replaceAll(' ', '');
      _correo.text = p.correo ?? '';
      _respNombre.text = p.responsableNombre ?? '';
      _respTelefono.text = p.responsableTelefono == null ? '' : telefono(p.responsableTelefono).replaceAll(' ', '');
      _respParentesco = p.responsableParentesco ?? 'Madre';
      _notas.text = p.notas ?? '';
      _nacimiento = p.fechaNacimiento;
      _sexo = p.sexo;
      _alertas = [...p.alertas];
      _optIn = p.optInWhatsapp;
      _optInMarketing = p.optInMarketing;
    }
  }

  @override
  void dispose() {
    for (final c in [_nombre, _apPaterno, _apMaterno, _telefono, _correo, _respNombre, _respTelefono, _notas]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validarTelefono(String? v, {bool requerido = false}) {
    if (v == null || v.trim().isEmpty) return requerido ? 'Requerido' : null;
    return aE164(v) == null ? 'Escribe 10 dígitos' : null;
  }

  Future<void> _agregarAlerta() async {
    final detalle = TextEditingController();
    var tipo = 'alergia';
    final r = await showDialog<AlertaMedica>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Alerta médica'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final t in const ['alergia', 'enfermedad', 'medicamento', 'embarazo', 'otro'])
                  ChoiceChip(
                    label: Text(t[0].toUpperCase() + t.substring(1)),
                    selected: tipo == t,
                    showCheckmark: false,
                    labelStyle: TextStyle(color: tipo == t ? Colors.white : AppColores.texto),
                    onSelected: (_) => setState(() => tipo = t),
                  ),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: detalle,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: switch (tipo) {
                    'alergia' => 'Alergia a…',
                    'medicamento' => 'Medicamento',
                    'enfermedad' => 'Enfermedad',
                    _ => 'Detalle',
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                final t = detalle.text.trim();
                if (t.isEmpty && tipo != 'embarazo') return;
                Navigator.pop(context, AlertaMedica(tipo: tipo, detalle: t.isEmpty ? 'Embarazo' : t));
              },
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );
    // El controlador no se libera aquí: el diálogo puede seguir animándose al cerrarse.
    if (r != null) setState(() => _alertas = [..._alertas, r]);
  }

  void _guardar() {
    if (!(_form.currentState?.validate() ?? false)) return;
    final tel = _telefono.text.trim().isEmpty ? null : aE164(_telefono.text);
    final telResp = _respTelefono.text.trim().isEmpty ? null : aE164(_respTelefono.text);
    final notifier = ref.read(pacientesProvider.notifier);

    final datos = Paciente(
      id: _original?.id ?? '',
      expediente: _original?.expediente ?? '',
      nombre: _nombre.text.trim(),
      apellidoPaterno: _apPaterno.text.trim(),
      apellidoMaterno: _apMaterno.text.trim().isEmpty ? null : _apMaterno.text.trim(),
      fechaNacimiento: _nacimiento,
      sexo: _sexo,
      telefono: tel,
      correo: _correo.text.trim().isEmpty ? null : _correo.text.trim(),
      alertas: _alertas,
      optInWhatsapp: _optIn,
      optInMarketing: _optIn && _optInMarketing,
      responsableNombre: _esMenor ? _respNombre.text.trim() : null,
      responsableParentesco: _esMenor ? _respParentesco : null,
      responsableTelefono: _esMenor ? telResp : null,
      estado: _original?.estado == EstadoPaciente.prospecto ? EstadoPaciente.activo : (_original?.estado ?? EstadoPaciente.activo),
      doctorTratanteId: _original?.doctorTratanteId,
      notas: _notas.text.trim().isEmpty ? null : _notas.text.trim(),
      creadoEn: _original?.creadoEn ?? DateTime.now(),
    );

    if (_original == null) {
      final nuevo = notifier.crear(datos);
      mostrarMensaje(context, 'Paciente registrado · Exp. ${nuevo.expediente}');
      context.pop(nuevo);
    } else {
      notifier.actualizar(datos);
      mostrarMensaje(context, 'Datos actualizados');
      context.pop(datos);
    }
  }

  @override
  Widget build(BuildContext context) {
    final duplicado = aE164(_telefono.text) == null
        ? null
        : ref.read(pacientesProvider.notifier).porTelefono(aE164(_telefono.text)!, excepto: _original?.id);
    final digitos = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)];

    return Scaffold(
      appBar: AppBar(
        title: Text(_original == null ? 'Nuevo paciente' : 'Editar paciente'),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => context.pop()),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          children: [
            const TituloSeccion('Datos personales'),
            TextFormField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre(s) *'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _apPaterno,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Apellido paterno *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _apMaterno,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Apellido materno'),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            CampoSelector(
              etiqueta: 'Fecha de nacimiento',
              valor: _nacimiento == null ? null : '${fechaNumerica(_nacimiento!)} · ${DateTime.now().year - _nacimiento!.year} años aprox.',
              icono: Icons.cake_outlined,
              onTap: () async {
                final f = await showDatePicker(
                  context: context,
                  initialDate: _nacimiento ?? DateTime(1990),
                  firstDate: DateTime(1920),
                  lastDate: DateTime.now(),
                  initialEntryMode: DatePickerEntryMode.input,
                );
                if (f != null) setState(() => _nacimiento = f);
              },
            ),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'F', label: Text('Femenino')),
                ButtonSegment(value: 'M', label: Text('Masculino')),
                ButtonSegment(value: 'X', label: Text('Otro')),
              ],
              selected: {?_sexo},
              emptySelectionAllowed: true,
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _sexo = v.isEmpty ? null : v.first),
            ),
            const TituloSeccion('Contacto'),
            TextFormField(
              controller: _telefono,
              keyboardType: TextInputType.phone,
              inputFormatters: digitos,
              decoration: const InputDecoration(labelText: 'Celular (WhatsApp)', prefixText: '+52 '),
              validator: (v) => _validarTelefono(v),
              onChanged: (_) => setState(() {}),
            ),
            if (duplicado != null) ...[
              const SizedBox(height: 6),
              BannerAlerta(
                'Este teléfono ya está registrado a ${duplicado.nombreCompleto} (Exp. ${duplicado.expediente}). Puede ser un familiar.',
                icono: Icons.info_outline,
                color: AppColores.aviso,
                fondo: AppColores.avisoClaro,
              ),
            ],
            const SizedBox(height: 10),
            TextFormField(
              controller: _correo,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Correo'),
              validator: (v) => (v != null && v.isNotEmpty && !v.contains('@')) ? 'Correo no válido' : null,
            ),
            if (_esMenor) ...[
              const TituloSeccion('Responsable (menor de edad)'),
              TextFormField(
                controller: _respNombre,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nombre del responsable *'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido para menores' : null,
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 6, children: [
                for (final par in const ['Madre', 'Padre', 'Tutor', 'Otro'])
                  ChoiceChip(
                    label: Text(par),
                    selected: _respParentesco == par,
                    showCheckmark: false,
                    labelStyle: TextStyle(color: _respParentesco == par ? Colors.white : AppColores.texto),
                    onSelected: (_) => setState(() => _respParentesco = par),
                  ),
              ]),
              const SizedBox(height: 10),
              TextFormField(
                controller: _respTelefono,
                keyboardType: TextInputType.phone,
                inputFormatters: digitos,
                decoration: const InputDecoration(labelText: 'Celular del responsable *', prefixText: '+52 '),
                validator: (v) => _validarTelefono(v, requerido: true),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Los mensajes de WhatsApp se enviarán al responsable.', style: TextStyle(fontSize: 12, color: AppColores.tenue)),
              ),
            ],
            TituloSeccion(
              'Alertas médicas',
              accion: TextButton.icon(onPressed: _agregarAlerta, icon: const Icon(Icons.add, size: 18), label: const Text('Agregar')),
            ),
            if (_alertas.isEmpty)
              const Text('Sin alertas registradas', style: TextStyle(color: AppColores.tenue))
            else
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final a in _alertas)
                  InputChip(
                    label: Text(a.texto),
                    backgroundColor: AppColores.peligroClaro,
                    labelStyle: const TextStyle(color: AppColores.peligro, fontWeight: FontWeight.w600),
                    deleteIconColor: AppColores.peligro,
                    onDeleted: () => setState(() => _alertas = _alertas.where((x) => x != a).toList()),
                  ),
              ]),
            const TituloSeccion('Consentimiento de comunicaciones'),
            Tarjeta(
              padding: EdgeInsets.zero,
              child: Column(children: [
                SwitchListTile(
                  value: _optIn,
                  onChanged: (v) => setState(() => _optIn = v),
                  title: const Text('Acepta recibir mensajes por WhatsApp', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Confirmaciones, recordatorios e indicaciones de sus citas', style: TextStyle(fontSize: 12)),
                ),
                const Divider(),
                SwitchListTile(
                  value: _optIn && _optInMarketing,
                  onChanged: _optIn ? (v) => setState(() => _optInMarketing = v) : null,
                  title: const Text('Acepta recordatorios de revisión y promociones'),
                  subtitle: const Text('Ej. recordatorio de limpieza cada 6 meses', style: TextStyle(fontSize: 12)),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _notas,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Notas administrativas (no clínicas)'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(onPressed: _guardar, child: Text(_original == null ? 'Registrar paciente' : 'Guardar cambios')),
        ),
      ),
    );
  }
}
