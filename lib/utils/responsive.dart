import 'package:flutter/material.dart';

/// Ancho ideal para una tarjeta centrada (formularios, diálogos de
/// login, etc.): usa [maximo] en pantallas grandes (PC/tablet en
/// horizontal), pero nunca más ancho que la pantalla disponible menos
/// un margen, para que quepa completa en celular o tablet en vertical
/// sin cortarse ni obligar a hacer scroll horizontal.
double anchoTarjeta(BuildContext context, double maximo) {
  final disponible = MediaQuery.of(context).size.width - 32;
  return maximo < disponible ? maximo : disponible;
}
