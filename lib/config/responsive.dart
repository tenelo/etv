import 'package:flutter/material.dart';

/// Fournit des dimensions proportionnelles à la taille de l'écran, pour éviter
/// de recalculer des seuils (`isSmallScreen ? a : b`) sur chaque écran.
///
/// Les fractions (`w`, `h`) sont relatives à la taille réelle de l'écran.
/// `sp` et `r` interpolent en continu par rapport à un écran de référence
/// (375×812, iPhone standard) puis bornent le résultat, pour rester lisibles
/// aussi bien sur petit que grand écran.
class Responsive {
  Responsive(this.width, this.height);

  factory Responsive.of(BoxConstraints constraints) =>
      Responsive(constraints.maxWidth, constraints.maxHeight);

  /// À utiliser quand seul un [BuildContext] est disponible (pas de
  /// [LayoutBuilder] à portée, ex. méthode appelée depuis `build`).
  factory Responsive.ofContext(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Responsive(size.width, size.height);
  }

  final double width;
  final double height;

  static const double _refWidth = 375;
  static const double _refHeight = 812;

  bool get isSmallScreen => height < 700 || width < 360;

  double get scaleWidth => width / _refWidth;
  double get scaleHeight => height / _refHeight;

  /// Largeur proportionnelle : [fraction] de la largeur d'écran.
  double w(double fraction) => width * fraction;

  /// Hauteur proportionnelle : [fraction] de la hauteur d'écran.
  double h(double fraction) => height * fraction;

  /// Taille de police mise à l'échelle par rapport à l'écran de référence,
  /// bornée entre [min] et [max] pour rester lisible.
  double sp(double base, {double? min, double? max}) {
    final value = base * scaleWidth;
    return value.clamp(min ?? base * 0.75, max ?? base * 1.35);
  }

  /// Rayon / espacement mis à l'échelle par rapport à l'écran de référence,
  /// borné entre [min] et [max].
  double r(double base, {double? min, double? max}) {
    final value = base * scaleWidth;
    return value.clamp(min ?? base * 0.6, max ?? base * 1.4);
  }
}

/// Enrobe [LayoutBuilder] et expose un [Responsive] prêt à l'emploi.
class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, Responsive r) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          builder(context, Responsive.of(constraints)),
    );
  }
}
