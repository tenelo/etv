import 'dart:convert';

import 'package:etv/config/app_colors.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// URL du backend ETV — à mettre à jour quand le conteneur ETV sera prêt
const String kBaseUrl = 'https://etv.tenelo.cloud';

enum AppThemeMode { etvRed, etvYellow }

class Config {
  static AppThemeMode activeTheme = AppThemeMode.etvRed;

  static AppColors get colors {
    switch (activeTheme) {
      case AppThemeMode.etvRed:
        return const EtvRedColors();
      case AppThemeMode.etvYellow:
        return const EtvYellowColors();
    }
  }

  static Future<void> chargerTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('theme');
    if (saved != null) {
      activeTheme = AppThemeMode.values.firstWhere(
        (t) => t.name == saved,
        orElse: () => AppThemeMode.etvRed,
      );
    }
  }

  static Future<void> sauvegarderTheme(AppThemeMode theme) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme', theme.name);
    activeTheme = theme;
  }
}

// Migration HTTP vers le backend ETV
class Connexion {
  static Future<Map<String, dynamic>> appelHTTP(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$kBaseUrl/$endpoint');
    try {
      final response = body == null
          ? await http.get(uri)
          : await http.post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(body),
            );

      if (response.statusCode != 200) {
        throw Exception('Erreur HTTP ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return {'success': false, 'message': 'Réponse invalide'};
    } catch (e) {
      throw Exception('Connexion au backend échouée');
    }
  }
}
