import 'package:flutter/material.dart';
import 'package:mysql1/mysql1.dart';

class Config {
  // on met les propriétés à static pour pouvoir y avoir accès
  //à distance sans avoir besoin d'instancier la classe
  static final colors = _Color();
}

class _Color {
  final couleurPrimaireA = const Color(0xFFb80916);
  final couleurPrimaireB = const Color(0xFF940002);
  final couleurPrimaireC = const Color.fromARGB(255, 205, 152, 157);
  final interieurDuCar = const Color.fromARGB(121, 245, 210, 210);
  final couleurSecondaireA = const Color(0xFFf4a52e);
  final couleurSecondaireB = const Color(0xFFf29400);
  final couleurTertiaire = const Color(0xFFfbe995);

  // COULEURS MVST

  final bleuClaire = const Color(0xFF004f71);
  final bleuFonce = const Color(0xFF0a3752);
  final bleuFonce2 = const Color.fromARGB(199, 124, 171, 201);
  final jauneClaire = const Color(0xFFdec33e);
  final jauneFonce = const Color(0xFFffcb05);
  final bar = const Color(0xFF63A1BA);
  final jauneBlanc = const Color.fromARGB(255, 250, 244, 178);
  final vertA = const Color(0xff128760);
  final vertB = const Color(0xff1a5441);
  final bleuA = const Color.fromARGB(221, 18, 136, 233);
  final bleuB = const Color.fromARGB(255, 29, 60, 106);
}

class Connexion {
  static Future<MySqlConnection> connexionDB() async {
    try {
      final conn = await MySqlConnection.connect(ConnectionSettings(
        host: 'srv1582.hstgr.io',
        port: 3306,
        user: 'u232422107_t_etv',
        password: 't_etv_P@ss9',
        db: 'u232422107_etv',
      ));
      return conn;
    } catch (e) {
      throw Exception(
          'Connexion à la base de données échouée'); // Lève une exception
    }
  }
}
