import 'package:flutter/material.dart';

abstract class AppColors {
  // ── Rouges ETV ────────────────────────────────────────────────────────────
  /// Rouge vif : celui du bouton « Choisir ma place » de l'accueil.
  Color get rougeVif;

  /// Rouge principal ETV (bordeaux).
  Color get rougeBordeau;

  /// Bordeaux plus vif (0xFF940002).
  Color get rougeBordeau2;

  /// Bordeaux très foncé (0xFF3D0A0E).
  Color get rougeBordeau3;

  /// Variante de rougeBordeau2 (ARGB 255, 148, 0, 2).
  Color get rougeBordeau2B;

  /// Fond de la page de chargement.
  Color get ecranDeChargement;

  /// Rose moyen (bordures, plan de sièges).
  Color get rougeRose;

  /// Rose plus vif (ARGB 255, 233, 150, 158).
  Color get rougeRose2;

  /// Siège occupé dans les plans de car (choix de place).
  Color get placeOccupee;

  /// Siège occupé dans le plan du car VIP.
  Color get placeOccupeeVip;

  /// Place choisie par moi dans le plan du car standard.
  Color get placeOccupeeParMoi;

  /// Place choisie par moi dans le plan du car VIP.
  Color get placeOccupeeParMoiVip;

  /// Place libre dans le plan du car VIP.
  Color get placeDispoVip;

  /// Rose très pâle (fond des écrans).
  Color get rosePale;

  /// Icône et libellé de l'onglet actif de la barre de navigation du bas.
  Color get couleurBottomVavBar;

  // ── Couleurs de base ─────────────────────────────────────────────────────
  Color get couleurDfond;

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
}

// ─── Palette ETV ──────────────────────────────────────
class EtvRedColors implements AppColors {
  const EtvRedColors();

  // ── Rouges ETV ────────────────────────────────────────────────────────────
  @override
  Color get rougeVif => const Color(0xFFC8102E);
  @override
  Color get rougeBordeau => const Color(0xFF5F1E22);
  @override
  Color get ecranDeChargement => const Color.fromARGB(255, 99, 6, 13);
  @override
  Color get rougeBordeau2 => const Color(0xFF940002);
  @override
  Color get rougeBordeau2B => const Color.fromARGB(255, 160, 0, 2);
  @override
  Color get rougeBordeau3 => const Color(0xFF3D0A0E);
  @override
  Color get rougeRose => const Color(0xFFCD989D);
  @override
  Color get rougeRose2 => const Color.fromARGB(255, 243, 121, 133);
  @override
  Color get placeOccupee => const Color.fromARGB(255, 232, 190, 194);
  @override
  Color get placeOccupeeParMoi => const Color.fromARGB(255, 227, 191, 12);
  @override
  Color get placeOccupeeVip => const Color(0xFFCD989D);
  @override
  Color get placeDispoVip => const Color.fromARGB(255, 122, 32, 38);
  @override
  Color get placeOccupeeParMoiVip => const Color.fromARGB(255, 227, 191, 12);
  @override
  Color get rosePale => const Color(0xFFFFF2F2);
  @override
  // Color get couleurBottomVavBar => const Color.fromARGB(255, 211, 42, 45);
  Color get couleurBottomVavBar => const Color.fromARGB(255, 196, 6, 12);
  @override
  // ── Couleurs de base ──────────────────────────────────────────────────────
  @override
  Color get couleurDfond => const Color(0xFFb80916);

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
  Color get couleurInitiales => const Color(0xFFf4a52e);
}

/// Icône VIP unique de toute l'application (celle de l'onglet VIP de l'accueil).
const IconData kIconeVip = Icons.workspace_premium_outlined;
