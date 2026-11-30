/// Formatos en español de México sin depender de intl.
library;

const _dias = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
const _diasCortos = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
const _meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];
const _mesesCortos = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

String _dos(int n) => n.toString().padLeft(2, '0');
String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// 09:45
String hora(DateTime d) => '${_dos(d.hour)}:${_dos(d.minute)}';

/// 9:45 a. m.
String hora12(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${_dos(d.minute)} ${d.hour < 12 ? 'a. m.' : 'p. m.'}';
}

/// Lunes 9 de noviembre
String fechaLarga(DateTime d) => '${_cap(_dias[d.weekday - 1])} ${d.day} de ${_meses[d.month - 1]}';

/// 9 nov 2026
String fechaCorta(DateTime d) => '${d.day} ${_mesesCortos[d.month - 1]} ${d.year}';

/// 09/11/2026
String fechaNumerica(DateTime d) => '${_dos(d.day)}/${_dos(d.month)}/${d.year}';

/// Lun 9
String diaCorto(DateTime d) => '${_cap(_diasCortos[d.weekday - 1])} ${d.day}';

String nombreDia(DateTime d) => _cap(_dias[d.weekday - 1]);

String mesAnio(DateTime d) => '${_cap(_meses[d.month - 1])} ${d.year}';

/// Hoy, Mañana, Ayer o la fecha corta.
String fechaRelativa(DateTime d) {
  final hoy = soloFecha(DateTime.now());
  final dif = soloFecha(d).difference(hoy).inDays;
  if (dif == 0) return 'Hoy';
  if (dif == 1) return 'Mañana';
  if (dif == -1) return 'Ayer';
  return '${diaCorto(d)} ${_mesesCortos[d.month - 1]}';
}

/// "hace 5 min", "hace 2 h", o la fecha.
String haceCuanto(DateTime d) {
  final dif = DateTime.now().difference(d);
  if (dif.inMinutes < 1) return 'ahora';
  if (dif.inMinutes < 60) return 'hace ${dif.inMinutes} min';
  if (dif.inHours < 24) return 'hace ${dif.inHours} h';
  if (dif.inDays == 1) return 'ayer';
  return fechaCorta(d);
}

DateTime soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

bool mismoDia(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// $1,234.50
String moneda(num valor) {
  final negativo = valor < 0;
  final partes = valor.abs().toStringAsFixed(2).split('.');
  final entero = partes[0];
  final buffer = StringBuffer();
  for (var i = 0; i < entero.length; i++) {
    if (i > 0 && (entero.length - i) % 3 == 0) buffer.write(',');
    buffer.write(entero[i]);
  }
  return '${negativo ? '-' : ''}\$$buffer.${partes[1]}';
}

/// 1.5 → "1.5", 2.0 → "2"
String cantidad(num v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
}

/// +525512345678 → 55 1234 5678
String telefono(String? e164) {
  if (e164 == null) return '—';
  var t = e164.replaceAll(RegExp(r'[^0-9]'), '');
  if (t.startsWith('52') && t.length == 12) t = t.substring(2);
  if (t.length == 10) return '${t.substring(0, 2)} ${t.substring(2, 6)} ${t.substring(6)}';
  return e164;
}

/// Normaliza un teléfono mexicano de 10 dígitos a E.164 (+52…).
String? aE164(String entrada) {
  final t = entrada.replaceAll(RegExp(r'[^0-9]'), '');
  if (t.length == 10) return '+52$t';
  if (t.length == 12 && t.startsWith('52')) return '+$t';
  return null;
}
