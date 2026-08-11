import 'package:flutter/material.dart';

abstract class AppColors {
  // ── Couleurs de base ─────────────────────────────────────────────────────
  Color get couleurDfond;
  Color get bleuClaire;
  Color get bleuFonce;
  Color get bleuFonce2;
  Color get jauneBlanc;
  Color get vertA;
  Color get vertB;
  Color get bleuA;
  Color get bleuB;

  // ── ETV — écran d'accueil (rouge/orange) ─────────────────────────────────
  Color get couleurPrimaireA;
  Color get couleurPrimaireB;
  Color get couleurPrimaireC;
  Color get interieurDuCar;
  Color get couleurSecondaireA;
  Color get couleurSecondaireB;
  Color get couleurTertiaire;

  // ── Auth ──────────────────────────────────────────────────────────────────
  Color get authBackground;
  Color get authCardBackground;
  Color get authBorder;
  Color get authAccent;
  Color get authButton;
  Color get authButtonDisabled;
  Color get authTextPrimary;
  Color get authTextSecondary;
  Color get authDialogBackground;

  // ── Home & Models ─────────────────────────────────────────────────────────
  Color get homeBackground;
  Color get homeCardBackground;
  Color get homeBordurePetiteCarte;
  Color get homeAccent;
  Color get homeTextPrimary;
  Color get homeTabSelected;
  Color get homeTabUnselected;
  Color get homeDrawerBackground;
  Color get homeBandeauBackground;
  Color get homeBandeauBorder;

  // ── Design V2 ─────────────────────────────────────────────────────────────
  Color get homeHeaderTop;
  Color get homeHeaderBottom;
  Color get homeGrandeCarte;
  Color get homeButtonPrimary;
  Color get couleurInitiales;
  Color get couleurTicket;
}

// ─── Thème ETV Rouge/Orange (défaut ETV) ──────────────────────────────────────
class EtvRedColors implements AppColors {
  const EtvRedColors();

  // ── Couleurs de base ──────────────────────────────────────────────────────
  @override
  Color get couleurDfond => const Color(0xFFb80916);
  @override
  Color get bleuClaire => const Color(0xFF004f71);
  @override
  Color get bleuFonce => const Color(0xFF0a3752);
  @override
  Color get bleuFonce2 => const Color.fromARGB(199, 124, 171, 201);
  @override
  Color get jauneBlanc => const Color.fromARGB(255, 250, 244, 178);
  @override
  Color get vertA => const Color(0xFF128760);
  @override
  Color get vertB => const Color(0xFF1a5441);
  @override
  Color get bleuA => const Color.fromARGB(221, 18, 136, 233);
  @override
  Color get bleuB => const Color.fromARGB(255, 29, 60, 106);

  // ── ETV spécifiques ───────────────────────────────────────────────────────
  @override
  Color get couleurPrimaireA => const Color(0xFFb80916);
  @override
  Color get couleurPrimaireB => const Color(0xFF940002);
  @override
  Color get couleurPrimaireC => const Color.fromARGB(255, 205, 152, 157);
  @override
  Color get interieurDuCar => const Color.fromARGB(121, 245, 210, 210);
  @override
  Color get couleurSecondaireA => const Color(0xFFf4a52e);
  @override
  Color get couleurSecondaireB => const Color(0xFFf29400);
  @override
  Color get couleurTertiaire => const Color(0xFFfbe995);

  // ── Auth ──────────────────────────────────────────────────────────────────
  @override
  Color get authBackground => const Color(0xFF3D0A0E);
  @override
  Color get authCardBackground => const Color(0xFF5F1E22);
  @override
  Color get authBorder => const Color(0xFF80302A);
  @override
  Color get authAccent => const Color(0xFFf4a52e);
  @override
  Color get authButton => const Color(0xFFb80916);
  @override
  Color get authButtonDisabled => const Color(0xFF5F1E22);
  @override
  Color get authTextPrimary => const Color(0xFFFFFFFF);
  @override
  Color get authTextSecondary => const Color(0x80FFFFFF);
  @override
  Color get authDialogBackground => const Color(0xFF5F1E22);

  // ── Home ──────────────────────────────────────────────────────────────────
  //@override Color get homeBackground => const Color(0xFFFFF8F8);
  @override
  Color get homeBackground => const Color.fromARGB(255, 255, 242, 242);
  @override
  Color get homeCardBackground => const Color(0xFFFFFFFF);
  @override
  Color get homeBordurePetiteCarte => const Color.fromARGB(255, 255, 200, 150);
  @override
  Color get homeAccent => const Color(0xFFf4a52e);
  @override
  Color get homeTextPrimary => const Color(0xFF3D0A0E);
  @override
  Color get homeTabSelected => const Color(0xFFb80916);
  @override
  Color get homeTabUnselected => const Color(0xFF90A4AE);
  @override
  Color get homeDrawerBackground => const Color(0xFF940002);
  @override
  Color get homeBandeauBackground => const Color(0xFFFFEBEE);
  @override
  Color get homeBandeauBorder => const Color(0xFFFFCDD2);

  // ── V2 ────────────────────────────────────────────────────────────────────
  @override
  Color get homeHeaderTop => const Color(0xFFb80916);
  @override
  Color get homeHeaderBottom => const Color(0xFFe53935);
  @override
  Color get homeGrandeCarte => const Color.fromARGB(92, 255, 235, 238);
  @override
  Color get homeButtonPrimary => const Color(0xFFb80916);
  @override
  Color get couleurTicket => const Color.fromARGB(255, 255, 170, 100);
  @override
  Color get couleurInitiales => const Color(0xFFf4a52e);
}

// ─── Thème ETV Jaune  ───────────────────────────────────────────────────────
class EtvYellowColors implements AppColors {
  const EtvYellowColors();

  // ── Couleurs de base (identiques au thème rouge — sémantique fixe : plan de sièges) ──
  @override
  Color get couleurDfond => const Color(0xFFF2A900);
  @override
  Color get bleuClaire => const Color(0xFF004f71);
  @override
  Color get bleuFonce => const Color(0xFF0a3752);
  @override
  Color get bleuFonce2 => const Color.fromARGB(199, 124, 171, 201);
  @override
  Color get jauneBlanc => const Color.fromARGB(255, 250, 244, 178);
  @override
  Color get vertA => const Color(0xFF128760);
  @override
  Color get vertB => const Color(0xFF1a5441);
  @override
  Color get bleuA => const Color.fromARGB(221, 18, 136, 233);
  @override
  Color get bleuB => const Color.fromARGB(255, 29, 60, 106);

  // ── ETV spécifiques (jaune/ambre) ────────────────────────────────────────
  @override
  Color get couleurPrimaireA => const Color(0xFFF2A900);
  @override
  Color get couleurPrimaireB => const Color(0xFFC17900);
  @override
  Color get couleurPrimaireC => const Color.fromARGB(255, 255, 224, 163);
  @override
  Color get interieurDuCar => const Color.fromARGB(121, 255, 235, 190);
  @override
  Color get couleurSecondaireA => const Color(0xFFFF6F00);
  @override
  Color get couleurSecondaireB => const Color(0xFFE65100);
  @override
  Color get couleurTertiaire => const Color(0xFFFFF3C4);

  // ── Auth ──────────────────────────────────────────────────────────────────
  @override
  Color get authBackground => const Color(0xFF2B2107);
  @override
  Color get authCardBackground => const Color(0xFF4A3A0E);
  @override
  Color get authBorder => const Color(0xFF6B5717);
  @override
  Color get authAccent => const Color(0xFFFFC107);
  @override
  Color get authButton => const Color(0xFFF2A900);
  @override
  Color get authButtonDisabled => const Color(0xFF4A3A0E);
  @override
  Color get authTextPrimary => const Color(0xFFFFFFFF);
  @override
  Color get authTextSecondary => const Color(0x80FFFFFF);
  @override
  Color get authDialogBackground => const Color(0xFF4A3A0E);

  // ── Home ──────────────────────────────────────────────────────────────────
  @override
  Color get homeBackground => const Color(0xFFFFFDF5);
  @override
  Color get homeCardBackground => const Color(0xFFFFFFFF);
  @override
  Color get homeBordurePetiteCarte => const Color.fromARGB(255, 255, 224, 163);
  @override
  Color get homeAccent => const Color(0xFFFFC107);
  @override
  Color get homeTextPrimary => const Color(0xFF3D2E07);
  @override
  Color get homeTabSelected => const Color(0xFFF2A900);
  @override
  Color get homeTabUnselected => const Color(0xFF90A4AE);
  @override
  Color get homeDrawerBackground => const Color(0xFFC17900);
  @override
  Color get homeBandeauBackground => const Color(0xFFFFF8E1);
  @override
  Color get homeBandeauBorder => const Color(0xFFFFECB3);

  // ── V2 ────────────────────────────────────────────────────────────────────
  @override
  Color get homeHeaderTop => const Color(0xFFF2A900);
  @override
  Color get homeHeaderBottom => const Color(0xFFFFC107);
  @override
  Color get homeGrandeCarte => const Color.fromARGB(92, 255, 243, 196);
  @override
  Color get homeButtonPrimary => const Color(0xFFF2A900);
  @override
  Color get couleurTicket => const Color.fromARGB(255, 255, 213, 128);
  @override
  Color get couleurInitiales => const Color(0xFFFFC107);
}
