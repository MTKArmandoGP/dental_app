import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/demo/datos_demo.dart';
import '../data/models/catalogo.dart';

/// Fuente de datos de demostración. Al conectar la API se elimina.
final datosDemoProvider = Provider<DatosDemo>((ref) => DatosDemo.generar());

// ---------------------------------------------------------------------------
// Sesión
// ---------------------------------------------------------------------------

class Sesion {
  const Sesion({required this.usuario, required this.consultorio, required this.sucursal});
  final Usuario usuario;
  final String consultorio;
  final String sucursal;

  bool puede(Permiso p) => usuario.puede(p);
}

class SesionNotifier extends Notifier<Sesion?> {
  @override
  Sesion? build() => null;

  /// Devuelve un mensaje de error o null si el acceso fue correcto.
  Future<String?> iniciar(String correo, String contrasena) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final datos = ref.read(datosDemoProvider);
    final c = correo.trim().toLowerCase();
    Usuario? usuario;
    for (final u in datos.usuarios) {
      if (u.correo == c) usuario = u;
    }
    if (usuario == null || contrasena != contrasenaDemo) {
      return 'Correo o contraseña incorrectos';
    }
    state = Sesion(usuario: usuario, consultorio: datos.nombreConsultorio, sucursal: datos.sucursal);
    return null;
  }

  void cerrar() => state = null;
}

final sesionProvider = NotifierProvider<SesionNotifier, Sesion?>(SesionNotifier.new);

// ---------------------------------------------------------------------------
// Catálogos
// ---------------------------------------------------------------------------

class DoctoresNotifier extends Notifier<List<Doctor>> {
  @override
  List<Doctor> build() => ref.read(datosDemoProvider).doctores;

  Doctor? porId(String? id) {
    for (final d in state) {
      if (d.id == id) return d;
    }
    return null;
  }

  void cambiarCanalAvisos(String doctorId, CanalAvisos canal) {
    state = [for (final d in state) d.id == doctorId ? d.copyWith(canalAvisos: canal) : d];
  }
}

final doctoresProvider = NotifierProvider<DoctoresNotifier, List<Doctor>>(DoctoresNotifier.new);

final sillonesProvider = Provider<List<Sillon>>((ref) => ref.read(datosDemoProvider).sillones);

final tratamientosProvider = Provider<List<Tratamiento>>((ref) => ref.read(datosDemoProvider).tratamientos);

/// Búsquedas rápidas por id en los catálogos.
class Catalogo {
  Catalogo(this.doctores, this.sillones, this.tratamientos);
  final List<Doctor> doctores;
  final List<Sillon> sillones;
  final List<Tratamiento> tratamientos;

  Doctor? doctor(String? id) => _buscar(doctores, id, (d) => d.id);
  Sillon? sillon(String? id) => _buscar(sillones, id, (s) => s.id);
  Tratamiento? tratamiento(String? id) => _buscar(tratamientos, id, (t) => t.id);

  static T? _buscar<T>(List<T> lista, String? id, String Function(T) clave) {
    if (id == null) return null;
    for (final e in lista) {
      if (clave(e) == id) return e;
    }
    return null;
  }
}

final catalogoProvider = Provider<Catalogo>(
  (ref) => Catalogo(ref.watch(doctoresProvider), ref.watch(sillonesProvider), ref.watch(tratamientosProvider)),
);
