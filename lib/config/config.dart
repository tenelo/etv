import 'package:etv/config/app_colors.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kBaseUrl = 'https://etv.tenelo.cloud';

enum AppThemeMode { etvRed }

/// Apparence de l'accueil : sombre (défaut), claire (fond blanc), ou auto
/// (suit le mode clair/sombre du téléphone).
enum StyleAccueil { sombre, clair, auto }

class Config {
  static AppThemeMode activeTheme = AppThemeMode.etvRed;

  /// Apparence de l'accueil, écoutable pour reconstruire l'écran au changement.
  static final ValueNotifier<StyleAccueil> styleAccueil = ValueNotifier(
    StyleAccueil.clair,
  );

  /// true si l'accueil doit s'afficher en version claire.
  static bool accueilClair(BuildContext context) {
    switch (styleAccueil.value) {
      case StyleAccueil.sombre:
        return false;
      case StyleAccueil.clair:
        return true;
      case StyleAccueil.auto:
        return MediaQuery.platformBrightnessOf(context) == Brightness.light;
    }
  }

  static Future<void> sauvegarderStyleAccueil(StyleAccueil style) async {
    styleAccueil.value = style;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('styleAccueil', style.name);
  }

  static AppColors get colors {
    switch (activeTheme) {
      case AppThemeMode.etvRed:
        return const EtvRedColors();
    }
  }

  /// Charge le thème sauvegardé. À appeler avant runApp().
  static Future<void> chargerTheme() async {
    final prefs = await SharedPreferences.getInstance();
    // Le choix ETV Rouge / ETV Jaune a été retiré du menu : palette rouge
    // imposée (un ancien choix « jaune » sauvegardé est ignoré).
    activeTheme = AppThemeMode.etvRed;
    final style = prefs.getString('styleAccueil');
    if (style != null) {
      styleAccueil.value = StyleAccueil.values.firstWhere(
        (s) => s.name == style,
        orElse: () => StyleAccueil.clair,
      );
    }
  }

  /// Sauvegarde le thème actif.
  static Future<void> sauvegarderTheme(AppThemeMode theme) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme', theme.name);
    activeTheme = theme;
  }
}
