import 'package:flutter/material.dart';

class Config {
  // on met les propriétés à static pour pouvoir y avoir accès
  //à distance sans avoir besoin d'instancier la classe
  static final colors = _Color();
}

class _Color {
  final couleurPrimaireA = const Color(0xFFb80916);
  final couleurPrimaireB = const Color(0xFF940002);
  final couleurPrimaireC = const Color(0xFFaf0000);
  final couleurSecondaireA = const Color(0xFFf4a52e);
  final couleurSecondaireB = const Color(0xFFf29400);
  final couleurTertiaire = const Color(0xFFfbe995);
}
