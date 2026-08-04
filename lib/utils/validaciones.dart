import 'package:flutter/services.dart';

/// Validaciones de documentos usados en El Salvador (DUI, NIT, NRC).
class Validaciones {
  static final RegExp _dui = RegExp(r'^\d{8}-\d$');
  static final RegExp _nit = RegExp(r'^\d{4}-\d{6}-\d{3}-\d$');
  static final RegExp _nrc = RegExp(r'^\d{1,7}-?\d$');
  static final RegExp _correo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static bool esDuiValido(String valor) => _dui.hasMatch(valor.trim());

  static bool esNitValido(String valor) => _nit.hasMatch(valor.trim());

  static bool esNrcValido(String valor) => _nrc.hasMatch(valor.trim());

  static bool esCorreoValido(String valor) => _correo.hasMatch(valor.trim());

  /// Un teléfono de El Salvador son 8 dígitos (con o sin guion en medio).
  static bool esTelefonoValido(String valor) {
    final digitos = valor.replaceAll(RegExp(r'[^0-9]'), '');
    return digitos.length == 8;
  }

  /// Valida un DUI. Si [requerido] es false, un valor vacío es válido
  /// (útil para empleados de los que aún no se tiene el documento).
  static String? validarDui(String valor, {bool requerido = true}) {
    final texto = valor.trim();

    if (texto.isEmpty) {
      return requerido ? "Ingrese el DUI" : null;
    }

    if (!esDuiValido(texto)) {
      return "DUI inválido. Formato: 00000000-0";
    }

    return null;
  }

  static String? validarNit(String valor, {bool requerido = true}) {
    final texto = valor.trim();

    if (texto.isEmpty) {
      return requerido ? "Ingrese el NIT" : null;
    }

    if (!esNitValido(texto)) {
      return "NIT inválido. Formato: 0000-000000-000-0";
    }

    return null;
  }

  static String? validarNrc(String valor, {bool requerido = true}) {
    final texto = valor.trim();

    if (texto.isEmpty) {
      return requerido ? "Ingrese el NRC" : null;
    }

    if (!esNrcValido(texto)) {
      return "NRC inválido";
    }

    return null;
  }

  /// Correo y teléfono casi siempre son opcionales en este sistema: si
  /// están vacíos no se marca error, pero si se escribió algo, debe
  /// tener un formato válido.
  static String? validarCorreo(String valor, {bool requerido = false}) {
    final texto = valor.trim();

    if (texto.isEmpty) {
      return requerido ? "Ingrese el correo" : null;
    }

    if (!esCorreoValido(texto)) {
      return "Correo inválido";
    }

    return null;
  }

  static String? validarTelefono(String valor, {bool requerido = false}) {
    final texto = valor.trim();

    if (texto.isEmpty) {
      return requerido ? "Ingrese el teléfono" : null;
    }

    if (!esTelefonoValido(texto)) {
      return "Teléfono inválido (deben ser 8 dígitos)";
    }

    return null;
  }
}

/// Formatea el DUI mientras se escribe: 00000000-0
class DuiInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitos = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final limitados = digitos.length > 9 ? digitos.substring(0, 9) : digitos;

    final texto = limitados.length > 8
        ? '${limitados.substring(0, 8)}-${limitados.substring(8)}'
        : limitados;

    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}

/// Formatea el NIT mientras se escribe: 0000-000000-000-0
class NitInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitos = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final limitados = digitos.length > 14 ? digitos.substring(0, 14) : digitos;

    final buffer = StringBuffer();

    for (var i = 0; i < limitados.length; i++) {
      if (i == 4 || i == 10 || i == 13) buffer.write('-');
      buffer.write(limitados[i]);
    }

    final texto = buffer.toString();

    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}
