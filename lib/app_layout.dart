import 'package:flutter/material.dart';

class AppLayout {
  final double anchoPantalla;

  const AppLayout._(this.anchoPantalla);

  factory AppLayout.of(BuildContext context) {
    final ancho = MediaQuery.of(context).size.width;
    return AppLayout._(ancho);
  }

  bool get esMobil => anchoPantalla < 600;

  EdgeInsets get paddingPantalla =>
      EdgeInsets.all(esMobil ? 16.0 : 32.0);

  double get radioAvatar => esMobil ? 42.0 : 56.0;
}