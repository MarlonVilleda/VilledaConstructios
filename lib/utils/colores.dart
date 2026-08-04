import 'package:flutter/material.dart';

/// Paleta de marca de Constructora Villeda, para reutilizar en toda
/// la app (login, PDFs, botones, etc.) en lugar de repetir hex codes.
class Colores {
  static const primario = Color(0xff163A5F);
  static const primarioOscuro = Color(0xff0C2138);
  static const acento = Color(0xffE8A23B);
  static const acentoOscuro = Color(0xffC4841F);

  // Paleta clara estilo "dashboard premium": fondo gris azulado suave
  // (no blanco puro), tarjetas blancas con borde fino en vez de
  // sombra pesada.
  static const fondoClaro = Color(0xffEDF1F6);
  static const borde = Color(0xffE2E8F0);
  static const bordeSuave = Color(0xffF1F5F9);
  static const textoSecundario = Color(0xff64748B);
  static const textoTerciario = Color(0xff94A3B8);

  static const exito = Color(0xff22C55E);
  static const alerta = Color(0xffF59E0B);
  static const peligro = Color(0xffEF4444);
  static const violeta = Color(0xff8B5CF6);

  // Paleta oscura.
  static const fondoOscuro = Color(0xff0F172A);
  static const superficieOscura = Color(0xff1E293B);
  static const bordeOscuro = Color(0xff334155);
}

/// Helpers de color que se adaptan al modo claro/oscuro según
/// Theme.of(context).brightness, siguiendo el mismo patrón usado en
/// sidebar_principal.dart. Reemplaza los Colors.white / Colors.grey.shadeXXX
/// fijos que antes usaban las pantallas de la app.
extension TemaColores on BuildContext {
  bool get esOscuro => Theme.of(this).brightness == Brightness.dark;

  /// Fondo de tarjetas/formularios (blanco en claro, superficie oscura en oscuro).
  Color get colorFondoTarjeta =>
      esOscuro ? Colores.superficieOscura : Colors.white;

  /// Fondo suave para encabezados de tabla, estados vacíos, etc.
  Color get colorFondoSuave =>
      esOscuro ? Colores.bordeOscuro : Colores.bordeSuave;

  /// Texto principal (títulos, valores).
  Color get colorTextoPrincipal =>
      esOscuro ? Colors.white : const Color(0xff0F172A);

  /// Texto secundario (subtítulos, hints, labels).
  Color get colorTextoSecundario =>
      esOscuro ? Colores.textoTerciario : Colores.textoSecundario;

  /// Bordes de tarjetas/tablas.
  Color get colorBorde => esOscuro ? Colores.bordeOscuro : Colores.borde;
}
