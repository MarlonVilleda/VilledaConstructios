import 'package:intl/intl.dart';

final _dinero = NumberFormat('#,##0.00', 'en_US');
final _num2 = NumberFormat('#,##0.00', 'en_US');
final _precio4 = NumberFormat('#,##0.0000', 'en_US');

String dinero(double v) => '\$${_dinero.format(v)}';
String precio4(double v) => '\$${_precio4.format(v)}';
String num2(double v) => _num2.format(v);

String numeroEntero(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : _num2.format(v);

String fecha(DateTime d) => DateFormat('dd/MM/yyyy').format(d);
String hora(DateTime d) => DateFormat('HH:mm').format(d);

const _dias = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];
const _meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
];
const mesesCortos = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];

String fechaLarga(DateTime d) => '${_dias[d.weekday - 1]} ${d.day} de ${_meses[d.month - 1]}';
String mesAnio(DateTime d) => '${_meses[d.month - 1][0].toUpperCase()}${_meses[d.month - 1].substring(1)} ${d.year}';

String fechaRelativa(DateTime d) {
  final hoy = DateTime.now();
  final a = DateTime(hoy.year, hoy.month, hoy.day);
  final b = DateTime(d.year, d.month, d.day);
  final dif = a.difference(b).inDays;
  if (dif == 0) return 'Hoy ${hora(d)}';
  if (dif == 1) return 'Ayer';
  return DateFormat('dd/MM').format(d);
}

/// Convierte un monto a letras: 947.56 -> "NOVECIENTOS CUARENTA Y SIETE 56/100 DÓLARES".
String montoEnLetras(double monto) {
  final entero = monto.floor();
  final centavos = ((monto - entero) * 100).round();
  final letras = entero == 0 ? 'CERO' : _enLetras(entero);
  final moneda = entero == 1 ? 'DÓLAR' : 'DÓLARES';
  return '$letras ${centavos.toString().padLeft(2, '0')}/100 $moneda';
}

const _unidades = [
  '', 'UNO', 'DOS', 'TRES', 'CUATRO', 'CINCO', 'SEIS', 'SIETE', 'OCHO', 'NUEVE', 'DIEZ',
  'ONCE', 'DOCE', 'TRECE', 'CATORCE', 'QUINCE', 'DIECISÉIS', 'DIECISIETE', 'DIECIOCHO',
  'DIECINUEVE', 'VEINTE', 'VEINTIUNO', 'VEINTIDÓS', 'VEINTITRÉS', 'VEINTICUATRO',
  'VEINTICINCO', 'VEINTISÉIS', 'VEINTISIETE', 'VEINTIOCHO', 'VEINTINUEVE'
];
const _decenas = ['', '', '', 'TREINTA', 'CUARENTA', 'CINCUENTA', 'SESENTA', 'SETENTA', 'OCHENTA', 'NOVENTA'];
const _centenas = [
  '', 'CIENTO', 'DOSCIENTOS', 'TRESCIENTOS', 'CUATROCIENTOS', 'QUINIENTOS',
  'SEISCIENTOS', 'SETECIENTOS', 'OCHOCIENTOS', 'NOVECIENTOS'
];

String _menorMil(int n) {
  if (n == 100) return 'CIEN';
  final c = n ~/ 100;
  final r = n % 100;
  final partes = <String>[];
  if (c > 0) partes.add(_centenas[c]);
  if (r > 0) {
    if (r < 30) {
      partes.add(_unidades[r]);
    } else {
      final d = r ~/ 10, u = r % 10;
      partes.add(u == 0 ? _decenas[d] : '${_decenas[d]} Y ${_unidades[u]}');
    }
  }
  return partes.join(' ');
}

String _enLetras(int n) {
  if (n >= 1000000) {
    final m = n ~/ 1000000, r = n % 1000000;
    final txt = m == 1 ? 'UN MILLÓN' : '${_apocope(_enLetras(m))} MILLONES';
    return r == 0 ? txt : '$txt ${_enLetras(r)}';
  }
  if (n >= 1000) {
    final m = n ~/ 1000, r = n % 1000;
    final txt = m == 1 ? 'MIL' : '${_apocope(_menorMil(m))} MIL';
    return r == 0 ? txt : '$txt ${_menorMil(r)}';
  }
  return _menorMil(n);
}

/// "VEINTIUNO MIL" -> "VEINTIÚN MIL", "UNO MIL" -> "UN MIL".
String _apocope(String s) {
  if (s.endsWith('VEINTIUNO')) return '${s.substring(0, s.length - 9)}VEINTIÚN';
  if (s.endsWith('UNO')) return '${s.substring(0, s.length - 3)}UN';
  return s;
}
