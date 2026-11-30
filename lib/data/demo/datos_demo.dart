// Datos de demostración: los mismos de los mockups y de db/demo/datos_demo.sql.
// Se generan relativos al día de hoy para que la agenda siempre tenga citas.
// Al conectar la API, cada provider de lib/state reemplaza estos datos por llamadas HTTP.

import '../../core/utils/formato.dart';
import '../models/catalogo.dart';
import '../models/cita.dart';
import '../models/cobros.dart';
import '../models/expediente.dart';
import '../models/inventario.dart';
import '../models/mensajes.dart';
import '../models/paciente.dart';

const contrasenaDemo = 'Demo2026!';

class DatosDemo {
  DatosDemo._({
    required this.nombreConsultorio,
    required this.sucursal,
    required this.usuarios,
    required this.doctores,
    required this.sillones,
    required this.tratamientos,
    required this.pacientes,
    required this.citas,
    required this.odontogramas,
    required this.notas,
    required this.planes,
    required this.archivos,
    required this.cargos,
    required this.pagos,
    required this.materiales,
    required this.lotes,
    required this.movimientos,
    required this.conversaciones,
    required this.notificaciones,
  });

  final String nombreConsultorio;
  final String sucursal;
  final List<Usuario> usuarios;
  final List<Doctor> doctores;
  final List<Sillon> sillones;
  final List<Tratamiento> tratamientos;
  final List<Paciente> pacientes;
  final List<Cita> citas;
  final Map<String, List<RegistroDental>> odontogramas;
  final List<NotaEvolucion> notas;
  final List<PlanTratamiento> planes;
  final List<ArchivoClinico> archivos;
  final List<Cargo> cargos;
  final List<Pago> pagos;
  final List<MaterialDental> materiales;
  final List<Lote> lotes;
  final List<MovimientoInventario> movimientos;
  final List<Conversacion> conversaciones;
  final List<Notificacion> notificaciones;

  factory DatosDemo.generar() {
    final ahora = DateTime.now();
    final hoy = soloFecha(ahora);
    DateTime en(int dias, int h, [int m = 0]) => DateTime(hoy.year, hoy.month, hoy.day + dias, h, m);

    // Horario: lunes a viernes 9–14 y 16–19; la Dra. Núñez también sábado 9–13.
    const entreSemana = <RangoHorario>[(inicio: 540, fin: 840), (inicio: 960, fin: 1140)];
    final horarioBase = {for (var d = 1; d <= 5; d++) d: entreSemana};
    final horarioNunez = {...horarioBase, 6: const <RangoHorario>[(inicio: 540, fin: 780)]};

    final doctores = [
      Doctor(
        id: 'd-lopez',
        nombre: 'Dra. Laura López',
        especialidad: 'Ortodoncia',
        color: 0xFF0E7C86,
        cedula: '12345678',
        telefono: '+525500000101',
        canalAvisos: CanalAvisos.ambos,
        horario: horarioBase,
      ),
      Doctor(
        id: 'd-rios',
        nombre: 'Dr. Andrés Ríos',
        especialidad: 'Endodoncia',
        color: 0xFF3B6FD8,
        cedula: '23456789',
        telefono: '+525500000102',
        canalAvisos: CanalAvisos.whatsapp,
        comisionPorcentaje: 40,
        horario: horarioBase,
      ),
      Doctor(
        id: 'd-nunez',
        nombre: 'Dra. Paola Núñez',
        especialidad: 'Odontología general',
        color: 0xFF2E9E6A,
        cedula: '34567890',
        comisionPorcentaje: 35,
        horario: horarioNunez,
      ),
      Doctor(
        id: 'd-hig',
        nombre: 'Higienista Ana Paz',
        especialidad: 'Higiene dental',
        color: 0xFFD98E04,
        canalAvisos: CanalAvisos.ninguno,
        horario: horarioBase,
      ),
    ];

    const usuarios = [
      Usuario(id: 'u-lopez', nombre: 'Dra. Laura López', correo: 'laura.lopez@sonrie.demo', rol: Rol.titular, doctorId: 'd-lopez'),
      Usuario(id: 'u-rios', nombre: 'Dr. Andrés Ríos', correo: 'andres.rios@sonrie.demo', rol: Rol.doctor, doctorId: 'd-rios'),
      Usuario(id: 'u-recep', nombre: 'Mónica Salas', correo: 'recepcion@sonrie.demo', rol: Rol.recepcion),
    ];

    const sillones = [
      Sillon(id: 's1', nombre: 'Sillón 1'),
      Sillon(id: 's2', nombre: 'Sillón 2'),
      Sillon(id: 's3', nombre: 'Sillón 3'),
      Sillon(id: 's4', nombre: 'Sillón 4'),
    ];

    // Materiales (mismos códigos que la base)
    const materiales = [
      MaterialDental(id: 'm-ane', codigo: 'ANE-001', nombre: 'Lidocaína 2% c/epinefrina', categoria: 'Anestésicos', unidad: 'cartucho', minimo: 20, maximo: 50, costo: 12.5, proveedor: 'Depósito Dental MX', codigoBarras: '7501000110014'),
      MaterialDental(id: 'm-res', codigo: 'RES-A2', nombre: 'Resina compuesta A2 (jeringa 4 g)', categoria: 'Restauración', unidad: 'jeringa', minimo: 6, maximo: 20, costo: 380, proveedor: 'Dental Pro', codigoBarras: '7501000110021'),
      MaterialDental(id: 'm-gua', codigo: 'DES-GN-M', nombre: 'Guantes de nitrilo M (caja 100)', categoria: 'Desechables', unidad: 'caja', minimo: 8, maximo: 20, costo: 145, proveedor: 'Depósito Dental MX', codigoBarras: '7501000110038'),
      MaterialDental(id: 'm-lim', codigo: 'END-LK', nombre: 'Limas K #15–40 (kit)', categoria: 'Endodoncia', unidad: 'kit', minimo: 4, maximo: 10, costo: 310, controlaLote: false, proveedor: 'Endo Supply'),
      MaterialDental(id: 'm-adh', codigo: 'RES-ADH', nombre: 'Adhesivo universal 5 ml', categoria: 'Restauración', unidad: 'frasco', minimo: 2, maximo: 6, costo: 890, proveedor: 'Dental Pro', codigoBarras: '7501000110045'),
      MaterialDental(id: 'm-hip', codigo: 'END-HIP', nombre: 'Hipoclorito de sodio 5.25% 1 L', categoria: 'Endodoncia', unidad: 'litro', minimo: 2, maximo: 6, costo: 95, proveedor: 'Endo Supply'),
      MaterialDental(id: 'm-eye', codigo: 'DES-EY', nombre: 'Eyectores de saliva (bolsa 100)', categoria: 'Desechables', unidad: 'bolsa', minimo: 3, maximo: 10, costo: 120, controlaLote: false, proveedor: 'Dental Pro'),
      MaterialDental(id: 'm-ibu', codigo: 'MED-IBU', nombre: 'Ibuprofeno 400 mg (muestra)', categoria: 'Medicamentos', unidad: 'caja', minimo: 20, maximo: 60, costo: 18, proveedor: 'Farmacéutica Norte', codigoBarras: '7501000110052'),
    ];

    final lotes = [
      Lote(id: 'l-ane-1', materialId: 'm-ane', numero: 'L2309', caducidad: hoy.add(const Duration(days: 480))),
      Lote(id: 'l-ane-2', materialId: 'm-ane', numero: 'L2201', caducidad: hoy.add(const Duration(days: 60))),
      Lote(id: 'l-res-1', materialId: 'm-res', numero: 'R118', caducidad: hoy.add(const Duration(days: 640))),
      Lote(id: 'l-gua-1', materialId: 'm-gua', numero: 'G77', caducidad: hoy.add(const Duration(days: 25))),
      Lote(id: 'l-adh-1', materialId: 'm-adh', numero: 'A903', caducidad: hoy.add(const Duration(days: 20))),
      Lote(id: 'l-hip-1', materialId: 'm-hip', numero: 'H12', caducidad: hoy.add(const Duration(days: 300))),
      Lote(id: 'l-ibu-1', materialId: 'm-ibu', numero: 'M221', caducidad: hoy.add(const Duration(days: 200))),
    ];

    final inicial = hoy.subtract(const Duration(days: 30));
    MovimientoInventario entrada(String id, String mat, String? lote, double c) => MovimientoInventario(
          id: id, materialId: mat, loteId: lote, tipo: TipoMovimiento.entrada, cantidad: c, fecha: inicial, referencia: 'Carga inicial');
    MovimientoInventario consumo(String id, String mat, String? lote, double c, String ref, int diasAtras) =>
        MovimientoInventario(
          id: id, materialId: mat, loteId: lote, tipo: TipoMovimiento.consumo, cantidad: -c,
          fecha: hoy.subtract(Duration(days: diasAtras)), referencia: ref);

    final movimientos = [
      entrada('mv1', 'm-ane', 'l-ane-1', 9),
      entrada('mv2', 'm-ane', 'l-ane-2', 2),
      entrada('mv3', 'm-res', 'l-res-1', 14),
      entrada('mv4', 'm-gua', 'l-gua-1', 9),
      entrada('mv5', 'm-lim', null, 2),
      entrada('mv6', 'm-adh', 'l-adh-1', 3),
      entrada('mv7', 'm-hip', 'l-hip-1', 1),
      entrada('mv8', 'm-eye', null, 6),
      entrada('mv9', 'm-ibu', 'l-ibu-1', 40),
      consumo('mv10', 'm-ane', 'l-ane-2', 1, 'Resina 36 · Mariana Torres', 14),
      consumo('mv11', 'm-res', 'l-res-1', 0.25, 'Resina 36 · Mariana Torres', 14),
      consumo('mv12', 'm-adh', 'l-adh-1', 0.05, 'Resina 36 · Mariana Torres', 14),
      consumo('mv13', 'm-ane', 'l-ane-2', 1, 'Endodoncia 46 · Mariana Torres', 3),
      consumo('mv14', 'm-ane', 'l-ane-1', 1, 'Endodoncia 46 · Mariana Torres', 3),
      consumo('mv15', 'm-hip', 'l-hip-1', 0.05, 'Endodoncia 46 · Mariana Torres', 3),
    ];

    const tratamientos = [
      Tratamiento(id: 't-val', clave: 'VAL', nombre: 'Valoración / revisión', categoria: 'Diagnóstico', duracionMin: 30, precio: 300),
      Tratamiento(id: 't-prof', clave: 'PROF', nombre: 'Limpieza y profilaxis', categoria: 'Preventiva', duracionMin: 45, precio: 800,
          materiales: {'m-eye': 0.02, 'm-gua': 0.02}),
      Tratamiento(id: 't-sell', clave: 'SELL', nombre: 'Sellador de fosetas', categoria: 'Preventiva', duracionMin: 20, precio: 450, porPieza: true),
      Tratamiento(id: 't-res', clave: 'RES', nombre: 'Resina', categoria: 'Restauradora', duracionMin: 45, precio: 1200, porPieza: true,
          indicacionesPost: 'Evita alimentos duros por 2 horas. Puede haber sensibilidad leve unos días.',
          materiales: {'m-ane': 1, 'm-res': 0.25, 'm-adh': 0.05, 'm-gua': 0.02}),
      Tratamiento(id: 't-endo', clave: 'ENDO', nombre: 'Endodoncia molar', categoria: 'Endodoncia', duracionMin: 90, precio: 4500, porPieza: true, sesiones: 3,
          indicacionesPost: 'Toma el analgésico indicado. Evita masticar de ese lado hasta la siguiente sesión.',
          materiales: {'m-ane': 2, 'm-hip': 0.05, 'm-gua': 0.02}),
      Tratamiento(id: 't-endoa', clave: 'ENDOA', nombre: 'Endodoncia anterior', categoria: 'Endodoncia', duracionMin: 60, precio: 3200, porPieza: true, sesiones: 2,
          materiales: {'m-ane': 1, 'm-hip': 0.05}),
      Tratamiento(id: 't-ext', clave: 'EXT', nombre: 'Extracción simple', categoria: 'Cirugía', duracionMin: 45, precio: 1000, porPieza: true,
          indicacionesPost: 'Muerde la gasa 30 min. No escupas ni uses popote 24 h. Alimentos fríos y blandos.',
          materiales: {'m-ane': 2}),
      Tratamiento(id: 't-extq', clave: 'EXTQ', nombre: 'Extracción de tercer molar', categoria: 'Cirugía', duracionMin: 60, precio: 3500, porPieza: true,
          materiales: {'m-ane': 3}),
      Tratamiento(id: 't-corz', clave: 'CORZ', nombre: 'Corona de zirconia', categoria: 'Prótesis', duracionMin: 60, precio: 6800, porPieza: true, sesiones: 2),
      Tratamiento(id: 't-ortb', clave: 'ORTB', nombre: 'Colocación de brackets', categoria: 'Ortodoncia', duracionMin: 90, precio: 12000),
      Tratamiento(id: 't-orta', clave: 'ORTA', nombre: 'Ajuste de ortodoncia', categoria: 'Ortodoncia', duracionMin: 30, precio: 700),
      Tratamiento(id: 't-urg', clave: 'URG', nombre: 'Dolor o urgencia', categoria: 'Diagnóstico', duracionMin: 30, precio: 500),
      Tratamiento(id: 't-blan', clave: 'BLAN', nombre: 'Blanqueamiento', categoria: 'Estética', duracionMin: 60, precio: 3500),
      Tratamiento(id: 't-rxp', clave: 'RXP', nombre: 'Radiografía periapical', categoria: 'Diagnóstico', duracionMin: 10, precio: 250, porPieza: true),
    ];

    Paciente pac(String id, String exp, String n, String ap, String am, DateTime? nac, String sexo, String? tel,
            {List<AlertaMedica> alertas = const [], EstadoPaciente estado = EstadoPaciente.activo, String doctor = 'd-lopez'}) =>
        Paciente(
          id: id, expediente: exp, nombre: n, apellidoPaterno: ap, apellidoMaterno: am, fechaNacimiento: nac,
          sexo: sexo, telefono: tel, alertas: alertas, optInWhatsapp: tel != null, estado: estado,
          doctorTratanteId: doctor, creadoEn: hoy.subtract(const Duration(days: 200)),
        );

    final pacientes = [
      pac('p-mariana', '000001', 'Mariana', 'Torres', 'Vega', DateTime(1994, 3, 12), 'F', '+525500001001',
          alertas: const [AlertaMedica(tipo: 'alergia', detalle: 'Penicilina')]),
      pac('p-jorge', '000002', 'Jorge', 'Hernández', 'Ruiz', DateTime(1980, 7, 2), 'M', '+525500001002', doctor: 'd-rios'),
      pac('p-sofia', '000003', 'Sofía', 'Ramírez', 'Cano', DateTime(hoy.year - 15, 11, 20), 'F', null).copyWith(
        responsableNombre: 'Verónica Cano',
        responsableParentesco: 'Madre',
        responsableTelefono: '+525500001903',
        optInWhatsapp: true,
      ),
      pac('p-luis', '000004', 'Luis', 'Mendoza', 'Ortega', DateTime(1988, 1, 15), 'M', '+525500001004', doctor: 'd-rios',
          alertas: const [AlertaMedica(tipo: 'medicamento', detalle: 'Anticoagulante (warfarina)')]),
      pac('p-ana', '000005', 'Ana', 'Gutiérrez', 'Lara', DateTime(1975, 5, 30), 'F', '+525500001005'),
      pac('p-pedro', '000006', 'Pedro', 'Castillo', 'Mora', DateTime(1969, 9, 9), 'M', '+525500001006',
          alertas: const [AlertaMedica(tipo: 'enfermedad', detalle: 'Diabetes tipo 2')]),
      pac('p-carmen', '000007', 'Carmen', 'Díaz', 'Soto', DateTime(1991, 12, 1), 'F', '+525500001007', doctor: 'd-rios'),
      pac('p-tomas', '000008', 'Tomás', 'Vargas', 'León', null, 'M', '+525500001008', estado: EstadoPaciente.prospecto, doctor: 'd-nunez'),
    ];

    Cita cita(String id, String p, String d, String s, String t, DateTime ini, int min,
            {EstadoCita estado = EstadoCita.agendada, OrigenCita origen = OrigenCita.recepcion, int recordatorios = 0, String? motivoCancelacion}) =>
        Cita(
          id: id, pacienteId: p, doctorId: d, sillonId: s, tratamientoId: t, inicio: ini,
          fin: ini.add(Duration(minutes: min)), estado: estado, origen: origen,
          recordatoriosEnviados: recordatorios, motivoCancelacion: motivoCancelacion,
          confirmadaEn: estado == EstadoCita.confirmada ? ahora.subtract(const Duration(hours: 20)) : null,
          confirmacionCanal: estado == EstadoCita.confirmada ? 'whatsapp' : null,
          historial: [
            EventoCita(fecha: ini.subtract(const Duration(days: 5)), descripcion: 'Agendada desde ${origen.etiqueta}'),
            if (recordatorios > 0)
              EventoCita(fecha: ini.subtract(const Duration(hours: 24)), descripcion: 'Recordatorio enviado por WhatsApp'),
            if (estado == EstadoCita.confirmada)
              EventoCita(fecha: ini.subtract(const Duration(hours: 20)), descripcion: 'Confirmó por WhatsApp'),
            if (estado == EstadoCita.cancelada)
              EventoCita(fecha: ini.subtract(const Duration(hours: 18)), descripcion: 'Canceló por WhatsApp: ${motivoCancelacion ?? ''}'),
          ],
        );

    final citas = [
      // Hoy
      cita('c1', 'p-mariana', 'd-lopez', 's1', 't-res', en(0, 9), 45, estado: EstadoCita.enConsulta, recordatorios: 1),
      cita('c2', 'p-jorge', 'd-rios', 's2', 't-prof', en(0, 9, 45), 45, estado: EstadoCita.enSala, recordatorios: 1),
      cita('c3', 'p-tomas', 'd-nunez', 's3', 't-urg', en(0, 10), 30, origen: OrigenCita.whatsapp, estado: EstadoCita.confirmada, recordatorios: 1),
      cita('c4', 'p-sofia', 'd-lopez', 's1', 't-orta', en(0, 10, 30), 30, estado: EstadoCita.confirmada, origen: OrigenCita.app, recordatorios: 1),
      cita('c5', 'p-luis', 'd-rios', 's2', 't-endo', en(0, 11, 15), 90, recordatorios: 1),
      cita('c6', 'p-ana', 'd-rios', 's2', 't-ext', en(0, 12, 45), 30, estado: EstadoCita.cancelada, recordatorios: 1, motivoCancelacion: 'Viaje de trabajo'),
      cita('c7', 'p-pedro', 'd-lopez', 's1', 't-corz', en(0, 12, 30), 60, estado: EstadoCita.confirmada, recordatorios: 1),
      cita('c8', 'p-carmen', 'd-rios', 's3', 't-val', en(0, 13, 15), 30, estado: EstadoCita.confirmada, origen: OrigenCita.whatsapp, recordatorios: 1),
      // Próximos días
      cita('c9', 'p-mariana', 'd-rios', 's2', 't-endo', en(3, 10), 90, estado: EstadoCita.confirmada, recordatorios: 1),
      cita('c10', 'p-jorge', 'd-hig', 's4', 't-prof', en(1, 16), 45),
      cita('c11', 'p-ana', 'd-rios', 's2', 't-ext', en(2, 9, 30), 45),
      // Pasadas
      cita('c12', 'p-mariana', 'd-lopez', 's1', 't-res', en(-14, 11), 45, estado: EstadoCita.atendida),
      cita('c13', 'p-mariana', 'd-rios', 's2', 't-endo', en(-3, 12), 90, estado: EstadoCita.atendida),
    ];

    RegistroDental r(String id, int pieza, Superficie s, Hallazgo h, [EstadoHallazgo e = EstadoHallazgo.existente]) =>
        RegistroDental(id: id, pieza: pieza, superficie: s, hallazgo: h, estado: e, fecha: hoy.subtract(const Duration(days: 30)));

    final odontogramas = {
      'p-mariana': [
        r('o1', 18, Superficie.completa, Hallazgo.ausente),
        r('o2', 17, Superficie.o, Hallazgo.resina),
        r('o3', 16, Superficie.o, Hallazgo.resina),
        r('o4', 14, Superficie.o, Hallazgo.sellador),
        r('o5', 11, Superficie.m, Hallazgo.caries),
        r('o6', 21, Superficie.completa, Hallazgo.corona),
        r('o7', 26, Superficie.completa, Hallazgo.corona),
        r('o8', 24, Superficie.o, Hallazgo.caries),
        r('o9', 36, Superficie.o, Hallazgo.resina, EstadoHallazgo.realizado),
        r('o10', 45, Superficie.d, Hallazgo.caries),
        r('o11', 46, Superficie.o, Hallazgo.caries),
        r('o12', 46, Superficie.completa, Hallazgo.endodoncia, EstadoHallazgo.planificado),
        r('o13', 38, Superficie.completa, Hallazgo.ausente),
        r('o14', 48, Superficie.completa, Hallazgo.ausente),
      ],
      'p-luis': [
        r('o20', 36, Superficie.completa, Hallazgo.extraccionIndicada),
        r('o21', 37, Superficie.o, Hallazgo.amalgama),
      ],
    };

    final notas = [
      NotaEvolucion(
        id: 'n1', pacienteId: 'p-mariana', doctorId: 'd-lopez', creadaEn: en(-14, 11, 50), firmadaEn: en(-14, 11, 55),
        subjetivo: 'Revisión y restauración programada.',
        objetivo: 'Caries oclusal en 36, sin sintomatología pulpar.',
        analisis: 'Caries de esmalte y dentina en 36.',
        plan: 'Resina oclusal 36 realizada. Control en 6 meses.',
      ),
      NotaEvolucion(
        id: 'n2', pacienteId: 'p-mariana', doctorId: 'd-rios', creadaEn: en(-3, 13, 35), firmadaEn: en(-3, 13, 40),
        subjetivo: 'Dolor a la masticación en 46.',
        objetivo: 'Caries profunda OD, prueba de frío positiva prolongada.',
        analisis: 'Pulpitis irreversible 46.',
        plan: 'Endodoncia en 3 sesiones; corona de zirconia posterior. Sesión 1: acceso y conductometría.',
      ),
    ];

    final planes = [
      PlanTratamiento(
        id: 'pl1', folio: 193, pacienteId: 'p-mariana', doctorId: 'd-lopez', creadoEn: en(-20, 10),
        estado: EstadoPlan.enCurso, vigenciaHasta: hoy.add(const Duration(days: 40)),
        partidas: const [
          PlanPartida(id: 'pp1', tratamientoId: 't-prof', doctorId: 'd-hig', fase: 1, precio: 800, sesionesRealizadas: 1, estado: EstadoPartida.realizado),
          PlanPartida(id: 'pp2', tratamientoId: 't-res', doctorId: 'd-lopez', pieza: 36, superficies: [Superficie.o], fase: 1, precio: 1200, sesionesRealizadas: 1, estado: EstadoPartida.realizado),
          PlanPartida(id: 'pp3', tratamientoId: 't-endo', doctorId: 'd-rios', pieza: 46, fase: 2, precio: 4500, sesionesTotales: 3, sesionesRealizadas: 1, estado: EstadoPartida.enProceso),
          PlanPartida(id: 'pp4', tratamientoId: 't-res', doctorId: 'd-nunez', pieza: 24, superficies: [Superficie.o], fase: 2, precio: 1200),
          PlanPartida(id: 'pp5', tratamientoId: 't-corz', doctorId: 'd-lopez', pieza: 46, fase: 3, precio: 6800, sesionesTotales: 2),
        ],
      ),
    ];

    final cargos = [
      Cargo(id: 'cg1', pacienteId: 'p-mariana', concepto: 'Limpieza y profilaxis', importe: 800, fecha: en(-20, 11), partidaId: 'pp1', doctorId: 'd-hig'),
      Cargo(id: 'cg2', pacienteId: 'p-mariana', concepto: 'Resina pieza 36', importe: 1200, fecha: en(-14, 11, 55), partidaId: 'pp2', doctorId: 'd-lopez'),
      Cargo(id: 'cg3', pacienteId: 'p-mariana', concepto: 'Endodoncia molar pieza 46 (sesión 1/3)', importe: 1500, fecha: en(-3, 13, 40), partidaId: 'pp3', doctorId: 'd-rios'),
      Cargo(id: 'cg4', pacienteId: 'p-pedro', concepto: 'Valoración / revisión', importe: 300, fecha: en(-10, 12)),
    ];

    final pagos = [
      Pago(id: 'pg1', folio: 1, pacienteId: 'p-mariana', monto: 2000, metodo: MetodoPago.tarjetaDebito, fecha: en(-14, 12), referencia: 'AUT 482913', recibidoPor: 'Mónica Salas'),
    ];

    final conversaciones = [
      Conversacion(
        id: 'cv-tomas', telefono: '+525500001008', nombre: 'Tomás Vargas', pacienteId: 'p-tomas',
        mensajes: [
          MensajeWa(id: 'w1', entrante: true, texto: 'Hola, quiero agendar una cita', fecha: ahora.subtract(const Duration(minutes: 50)), estado: EstadoMensaje.recibido),
          MensajeWa(id: 'w2', entrante: false, autor: 'Bot', texto: '¡Hola Tomás! Soy el asistente de citas de Clínica Dental Sonríe 🦷 ¿Qué necesitas?',
              botones: const ['Limpieza dental', 'Dolor o urgencia', 'Valoración'], fecha: ahora.subtract(const Duration(minutes: 50)), estado: EstadoMensaje.leido),
          MensajeWa(id: 'w3', entrante: true, texto: 'Dolor o urgencia', fecha: ahora.subtract(const Duration(minutes: 49)), estado: EstadoMensaje.recibido),
          MensajeWa(id: 'w4', entrante: false, autor: 'Bot', texto: 'Estos son los próximos espacios con la Dra. Núñez:',
              botones: const ['Hoy 10:00', 'Hoy 11:30', 'Ver más horarios'], fecha: ahora.subtract(const Duration(minutes: 49)), estado: EstadoMensaje.leido),
          MensajeWa(id: 'w5', entrante: true, texto: 'Hoy 10:00', fecha: ahora.subtract(const Duration(minutes: 48)), estado: EstadoMensaje.recibido),
          MensajeWa(id: 'w6', entrante: false, autor: 'Bot', texto: 'Listo ✅ Tu cita quedó para hoy a las 10:00 a. m. con la Dra. Núñez.',
              fecha: ahora.subtract(const Duration(minutes: 48)), estado: EstadoMensaje.leido),
          MensajeWa(id: 'w7', entrante: true, texto: '¿Tienen estacionamiento?', fecha: ahora.subtract(const Duration(minutes: 30)), estado: EstadoMensaje.recibido),
        ],
        noLeidos: 1,
      ),
      Conversacion(
        id: 'cv-sofia', telefono: '+525500001903', nombre: 'Verónica Cano (mamá de Sofía)', pacienteId: 'p-sofia',
        mensajes: [
          MensajeWa(id: 'w10', entrante: false, esPlantilla: true, texto: 'Hola Sofía 👋 Te recordamos tu cita en Clínica Dental Sonríe: hoy, 10:30 a. m., Ajuste de ortodoncia con la Dra. López. ¿Nos confirmas tu asistencia?',
              botones: const ['Confirmar', 'Reagendar', 'Cancelar'], fecha: ahora.subtract(const Duration(hours: 22)), estado: EstadoMensaje.leido),
          MensajeWa(id: 'w11', entrante: true, texto: 'Confirmar', fecha: ahora.subtract(const Duration(hours: 21)), estado: EstadoMensaje.recibido),
          MensajeWa(id: 'w12', entrante: false, autor: 'Bot', texto: '¡Gracias! Tu cita quedó confirmada ✅ Te sugerimos llegar 10 minutos antes.',
              fecha: ahora.subtract(const Duration(hours: 21)), estado: EstadoMensaje.leido),
        ],
      ),
      Conversacion(
        id: 'cv-luis', telefono: '+525500001004', nombre: 'Luis Mendoza', pacienteId: 'p-luis',
        mensajes: [
          MensajeWa(id: 'w20', entrante: false, esPlantilla: true, texto: 'Hola Luis, te recordamos tu cita en Clínica Dental Sonríe: hoy, 11:15 a. m., Endodoncia molar con el Dr. Ríos. ¿Nos confirmas tu asistencia?',
              botones: const ['Confirmar', 'Reagendar', 'Cancelar'], fecha: ahora.subtract(const Duration(hours: 26)), estado: EstadoMensaje.entregado),
        ],
      ),
    ];

    final notificaciones = [
      Notificacion(id: 'nt1', tipo: TipoNotificacion.citaNueva, titulo: 'Nueva cita agendada por WhatsApp',
          cuerpo: 'Tomás Vargas · Dolor o urgencia · Hoy 10:00 con la Dra. Núñez', fecha: ahora.subtract(const Duration(minutes: 48)), ruta: '/agenda'),
      Notificacion(id: 'nt2', tipo: TipoNotificacion.mensaje, titulo: 'Mensaje nuevo de Tomás Vargas',
          cuerpo: '¿Tienen estacionamiento?', fecha: ahora.subtract(const Duration(minutes: 30)), ruta: '/mas/mensajes/cv-tomas'),
      Notificacion(id: 'nt3', tipo: TipoNotificacion.citaCancelada, titulo: 'Cita cancelada por la paciente',
          cuerpo: 'Ana Gutiérrez — hoy 12:45. Motivo: viaje de trabajo.', fecha: ahora.subtract(const Duration(hours: 18)), ruta: '/agenda'),
      Notificacion(id: 'nt4', tipo: TipoNotificacion.inventario, titulo: 'Inventario bajo',
          cuerpo: 'Lidocaína 2%: quedan 8 cartuchos (mínimo 20).', fecha: ahora.subtract(const Duration(hours: 3)), ruta: '/inventario/m-ane', leida: true),
      Notificacion(id: 'nt5', tipo: TipoNotificacion.citaConfirmada, titulo: 'Cita confirmada',
          cuerpo: 'Sofía Ramírez confirmó su cita de hoy a las 10:30.', fecha: ahora.subtract(const Duration(hours: 21)), ruta: '/agenda', leida: true),
    ];

    return DatosDemo._(
      nombreConsultorio: 'Clínica Dental Sonríe',
      sucursal: 'Sucursal Centro',
      usuarios: usuarios,
      doctores: doctores,
      sillones: sillones,
      tratamientos: tratamientos,
      pacientes: pacientes,
      citas: citas,
      odontogramas: odontogramas,
      notas: notas,
      planes: planes,
      archivos: const [],
      cargos: cargos,
      pagos: pagos,
      materiales: materiales,
      lotes: lotes,
      movimientos: movimientos,
      conversaciones: conversaciones,
      notificaciones: notificaciones,
    );
  }
}
