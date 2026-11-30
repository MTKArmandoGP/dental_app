import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/ids.dart';
import '../data/models/paciente.dart';
import 'base_providers.dart';

/// Con la API: GET /pacientes, POST /pacientes, PATCH /pacientes/{id}, POST /pacientes/{id}/consentimientos.
class PacientesNotifier extends Notifier<List<Paciente>> {
  @override
  List<Paciente> build() => ref.read(datosDemoProvider).pacientes;

  Paciente? porId(String? id) {
    if (id == null) return null;
    for (final p in state) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Busca por nombre, teléfono o número de expediente (sin distinguir acentos ni mayúsculas).
  List<Paciente> buscar(String texto) {
    final q = _normalizar(texto);
    final lista = [...state]..sort((a, b) => a.nombreCompleto.compareTo(b.nombreCompleto));
    if (q.isEmpty) return lista;
    final digitos = texto.replaceAll(RegExp(r'[^0-9]'), '');
    return lista.where((p) {
      if (_normalizar(p.nombreCompleto).contains(q)) return true;
      if (p.expediente.contains(q)) return true;
      if (digitos.length >= 4) {
        final tel = '${p.telefono ?? ''} ${p.responsableTelefono ?? ''}';
        if (tel.contains(digitos)) return true;
      }
      return false;
    }).toList();
  }

  /// Teléfono ya registrado en otro paciente (para avisar de posibles duplicados).
  Paciente? porTelefono(String e164, {String? excepto}) {
    for (final p in state) {
      if (p.id != excepto && p.telefono == e164) return p;
    }
    return null;
  }

  Paciente crear(Paciente datos) {
    final siguiente = state.fold<int>(0, (m, p) {
          final n = int.tryParse(p.expediente) ?? 0;
          return n > m ? n : m;
        }) +
        1;
    final nuevo = Paciente(
      id: nuevoId('p'),
      expediente: siguiente.toString().padLeft(6, '0'),
      nombre: datos.nombre,
      apellidoPaterno: datos.apellidoPaterno,
      apellidoMaterno: datos.apellidoMaterno,
      fechaNacimiento: datos.fechaNacimiento,
      sexo: datos.sexo,
      telefono: datos.telefono,
      correo: datos.correo,
      alertas: datos.alertas,
      optInWhatsapp: datos.optInWhatsapp,
      optInMarketing: datos.optInMarketing,
      responsableNombre: datos.responsableNombre,
      responsableParentesco: datos.responsableParentesco,
      responsableTelefono: datos.responsableTelefono,
      estado: datos.estado,
      doctorTratanteId: datos.doctorTratanteId,
      notas: datos.notas,
      creadoEn: DateTime.now(),
    );
    state = [...state, nuevo];
    return nuevo;
  }

  void actualizar(Paciente p) {
    state = [for (final x in state) x.id == p.id ? p : x];
  }

  static String _normalizar(String s) {
    const con = 'áéíóúüñÁÉÍÓÚÜÑ';
    const sin = 'aeiouunAEIOUUN';
    final b = StringBuffer();
    for (final ch in s.trim().split('')) {
      final i = con.indexOf(ch);
      b.write(i >= 0 ? sin[i] : ch);
    }
    return b.toString().toLowerCase();
  }
}

final pacientesProvider = NotifierProvider<PacientesNotifier, List<Paciente>>(PacientesNotifier.new);

final pacienteProvider = Provider.family<Paciente?, String>((ref, id) {
  for (final p in ref.watch(pacientesProvider)) {
    if (p.id == id) return p;
  }
  return null;
});
