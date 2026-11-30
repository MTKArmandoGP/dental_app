// Pruebas de la lógica de negocio (las mismas reglas que la base de datos).
// Ejecutar: flutter test

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_dental/core/utils/formato.dart';
import 'package:gestion_dental/data/models/catalogo.dart';
import 'package:gestion_dental/data/models/cita.dart';
import 'package:gestion_dental/data/models/cobros.dart';
import 'package:gestion_dental/data/models/expediente.dart';
import 'package:gestion_dental/data/models/inventario.dart';
import 'package:gestion_dental/features/expediente/odontograma_widget.dart';
import 'package:gestion_dental/state/avisos_provider.dart';
import 'package:gestion_dental/state/base_providers.dart';
import 'package:gestion_dental/state/citas_provider.dart';
import 'package:gestion_dental/state/cobros_provider.dart';
import 'package:gestion_dental/state/expediente_provider.dart';
import 'package:gestion_dental/state/inventario_provider.dart';
import 'package:gestion_dental/state/mensajes_provider.dart';
import 'package:gestion_dental/state/pacientes_provider.dart';
import 'package:gestion_dental/state/tratamientos_service.dart';

void main() {
  late ProviderContainer c;
  setUp(() => c = ProviderContainer());
  tearDown(() => c.dispose());

  group('Formato', () {
    test('moneda', () {
      expect(moneda(1234.5), r'$1,234.50');
      expect(moneda(1000000), r'$1,000,000.00');
      expect(moneda(-50), r'-$50.00');
    });
    test('teléfonos', () {
      expect(telefono('+525512345678'), '55 1234 5678');
      expect(aE164('55 1234 5678'), '+525512345678');
      expect(aE164('12345'), isNull);
    });
  });

  group('Sesión', () {
    test('login', () async {
      final s = c.read(sesionProvider.notifier);
      expect(await s.iniciar('laura.lopez@sonrie.demo', 'mal'), isNotNull);
      expect(await s.iniciar('laura.lopez@sonrie.demo', 'Demo2026!'), isNull);
      expect(c.read(sesionProvider)!.usuario.rol, Rol.titular);
    });
    test('recepción no ve expediente', () {
      expect(Rol.recepcion.permisos.contains(Permiso.expedienteVer), isFalse);
      expect(Rol.doctor.permisos.contains(Permiso.expedienteEditar), isTrue);
    });
  });

  group('Disponibilidad', () {
    const doc = Doctor(id: 'dx', nombre: 'Dr. X Y', especialidad: '', color: 0, horario: {
      1: [(inicio: 540, fin: 720)], // lunes 9:00–12:00
    });
    final lunes = DateTime(2030, 1, 7);
    final citas = [
      Cita(id: 'a', pacienteId: 'p', doctorId: 'dx', sillonId: 's1', inicio: DateTime(2030, 1, 7, 9), fin: DateTime(2030, 1, 7, 9, 45)),
      Cita(id: 'b', pacienteId: 'p', doctorId: 'otro', sillonId: 's2', inicio: DateTime(2030, 1, 7, 11), fin: DateTime(2030, 1, 7, 11, 30)),
      Cita(
          id: 'c', pacienteId: 'p', doctorId: 'dx', inicio: DateTime(2030, 1, 7, 10, 30), fin: DateTime(2030, 1, 7, 11),
          estado: EstadoCita.cancelada),
    ];
    List<String> horas({String? sillon, int dur = 30, DateTime? ahora}) => horariosDisponibles(
          doctor: doc, fecha: lunes, duracionMin: dur, citas: citas, sillonId: sillon, ahora: ahora ?? DateTime(2030, 1, 1),
        ).map(hora).toList();

    test('excluye lo ocupado; lo cancelado no ocupa', () {
      expect(horas(), ['10:00', '10:30', '11:00', '11:30']);
    });
    test('sillón ocupado por otro doctor', () => expect(horas(sillon: 's2'), isNot(contains('11:00'))));
    test('duración larga', () => expect(horas(dur: 90), ['10:00', '10:30']));
    test('no ofrece horarios pasados', () => expect(horas(ahora: DateTime(2030, 1, 7, 10, 15)), ['10:30', '11:00', '11:30']));
  });

  group('Agenda', () {
    test('no permite traslapes', () {
      final ag = c.read(citasProvider.notifier);
      final c1 = ag.porId('c1')!;
      expect(
        () => ag.crear(pacienteId: 'p-jorge', doctorId: 'd-lopez', inicio: c1.inicio.add(const Duration(minutes: 15)), duracionMin: 30),
        throwsA(isA<ErrorAgenda>()),
      );
    });
    test('transiciones de estado', () {
      final ag = c.read(citasProvider.notifier);
      expect(() => ag.cambiarEstado('c6', EstadoCita.confirmada), throwsA(isA<ErrorAgenda>()));
      ag
        ..cambiarEstado('c5', EstadoCita.enSala)
        ..cambiarEstado('c5', EstadoCita.enConsulta)
        ..cambiarEstado('c5', EstadoCita.atendida);
      expect(ag.porId('c5')!.estado, EstadoCita.atendida);
      expect(() => ag.cambiarEstado('c5', EstadoCita.cancelada), throwsA(isA<ErrorAgenda>()));
    });
    test('agendar genera un aviso del sistema', () {
      final avisos = <String>[];
      final c2 = ProviderContainer(overrides: [
        mostrarAvisoProvider.overrideWithValue((titulo, cuerpo, ruta) async => avisos.add(titulo)),
        simulacionDemoProvider.overrideWith(SimulacionApagada.new),
      ]);
      addTearDown(c2.dispose);
      c2.read(citasProvider.notifier).crear(
            pacienteId: 'p-mariana',
            doctorId: 'd-rios',
            inicio: DateTime.now().add(const Duration(days: 30)),
            duracionMin: 30,
          );
      expect(avisos, [startsWith('Nueva cita')]);
    });
    test('reagendar', () {
      final ag = c.read(citasProvider.notifier);
      final original = ag.porId('c11')!;
      final nueva = ag.reagendar('c11', inicio: original.inicio.add(const Duration(minutes: 30)));
      expect(ag.porId('c11')!.estado, EstadoCita.reagendada);
      expect(nueva.citaOrigenId, 'c11');
    });
  });

  group('Sesiones de tratamiento', () {
    test('cargo, inventario FEFO, comisión y avance', () {
      final srv = c.read(tratamientosServiceProvider);
      double anestesia() => c.read(existenciasProvider).firstWhere((e) => e.material.codigo == 'ANE-001').cantidad;
      final saldo0 = c.read(cuentaPacienteProvider('p-mariana')).saldo;
      final a0 = anestesia();

      final r = srv.registrarSesion(planId: 'pl1', partidaId: 'pp3');
      expect(r.sesion, 2);
      expect(r.monto, 1500);
      expect(anestesia(), a0 - 2);
      expect(c.read(inventarioProvider).existencia('m-ane', loteId: 'l-ane-2'), 0);
      expect(c.read(cuentaPacienteProvider('p-mariana')).saldo, saldo0 + 1500);
      expect(c.read(cobrosProvider).comisiones.where((x) => x.doctorId == 'd-rios').map((x) => x.monto), contains(600));

      srv.registrarSesion(planId: 'pl1', partidaId: 'pp3');
      final total = c.read(cobrosProvider).cargos.where((x) => x.partidaId == 'pp3').fold<double>(0, (s, x) => s + x.importe);
      expect(total, 4500);
      expect(() => srv.registrarSesion(planId: 'pl1', partidaId: 'pp3'), throwsA(isA<ErrorExpediente>()));
    });
    test('reparto de centavos', () {
      expect(montoSesion(total: 100, sesion: 1, totalSesiones: 3), 33.33);
      expect(montoSesion(total: 100, sesion: 3, totalSesiones: 3), 33.34);
    });
  });

  group('Cobros e inventario', () {
    test('pago reduce saldo', () {
      final antes = c.read(cuentaPacienteProvider('p-mariana')).saldo;
      c.read(cobrosProvider.notifier).registrarPago(pacienteId: 'p-mariana', monto: 500, metodo: MetodoPago.efectivo);
      expect(c.read(cuentaPacienteProvider('p-mariana')).saldo, antes - 500);
    });
    test('alta de material y búsqueda por código de barras', () {
      final inv = c.read(inventarioProvider.notifier);
      expect(inv.porCodigo('7501000110014')?.codigo, 'ANE-001');
      final m = inv.crearMaterial(
        const MaterialDental(id: '', codigo: 'res-a3', nombre: 'Resina A3', categoria: 'Restauración', unidad: 'jeringa', minimo: 4, codigoBarras: '7509999000011'),
        existenciaInicial: 10,
        lote: 'R200',
      );
      expect(m.codigo, 'RES-A3');
      expect(c.read(inventarioProvider).existencia(m.id), 10);
      expect(inv.porCodigo('7509999000011')?.id, m.id);
      expect(
        () => inv.crearMaterial(const MaterialDental(id: '', codigo: 'X-1', nombre: 'X', categoria: 'X', unidad: 'pieza', minimo: 1, codigoBarras: '7501000110014')),
        throwsArgumentError,
      );
    });
    test('alertas de existencia', () {
      final e = {for (final x in c.read(existenciasProvider)) x.material.codigo: x.estado};
      expect(e['ANE-001'], EstadoExistencia.bajoMinimo);
      expect(e['DES-GN-M'], EstadoExistencia.caducaPronto);
      expect(e['RES-A2'], EstadoExistencia.ok);
    });
  });

  group('Expediente y WhatsApp', () {
    test('nota firmada es inmutable', () {
      final notas = c.read(notasProvider.notifier);
      final n = notas.guardar(pacienteId: 'p-jorge', doctorId: 'd-rios', subjetivo: 's', objetivo: '', analisis: 'a', plan: 'p', firmar: true);
      expect(
        () => notas.guardar(id: n.id, pacienteId: 'p-jorge', doctorId: 'd-rios', subjetivo: 'x', objetivo: '', analisis: '', plan: ''),
        throwsA(isA<ErrorExpediente>()),
      );
    });
    test('ventana de 24 h', () {
      final cv = c.read(conversacionesProvider.notifier);
      expect(cv.responder('cv-luis', 'hola', 'X'), isNotNull);
      expect(cv.responder('cv-tomas', 'Sí', 'X'), isNull);
    });
    test('búsqueda de pacientes sin acentos', () {
      expect(c.read(pacientesProvider.notifier).buscar('tomas').map((p) => p.id), contains('p-tomas'));
    });
    test('superficie tocada en el odontograma', () {
      const t = 40.0;
      expect(superficieEnPunto(16, const Offset(20, 20), t), Superficie.o);
      expect(superficieEnPunto(16, const Offset(20, 2), t), Superficie.v); // superior: arriba = vestibular
      expect(superficieEnPunto(46, const Offset(20, 2), t), Superficie.l); // inferior: arriba = lingual
      expect(superficieEnPunto(16, const Offset(38, 20), t), Superficie.m); // cuadrante 1: mesial a la derecha
      expect(superficieEnPunto(26, const Offset(38, 20), t), Superficie.d); // cuadrante 2: distal a la derecha
    });
  });
}

class SimulacionApagada extends SimulacionNotifier {
  @override
  bool build() => false;
}
