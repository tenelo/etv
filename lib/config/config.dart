import 'package:etv/config/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  /// Charge le thème sauvegardé. À appeler avant runApp().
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

  /// Sauvegarde le thème actif.
  static Future<void> sauvegarderTheme(AppThemeMode theme) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme', theme.name);
    activeTheme = theme;
  }
}
