// Éléments communs aux écrans de choix des places (couleurs ETV).
import 'package:etv/config/config.dart';
import 'package:etv/services/compte_a_rebours.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;

TextStyle _mono(double taille, Color couleur, {double espacement = 1.2}) =>
    GoogleFonts.jetBrainsMono(
      fontSize: taille,
      fontWeight: FontWeight.w500,
      letterSpacing: espacement,
      color: couleur,
    );

/// Titre de barre sur deux lignes : trajet puis heure et classe.
class EnTeteTrajet extends StatelessWidget {
  const EnTeteTrajet({super.key, required this.trajet, required this.detail});

  final String trajet;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            trajet,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          detail,
          style: TextStyle(
            color: c.couleurTertiaire,
            fontWeight: FontWeight.w500,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }
}

/// Temps restant du parcours de réservation, dans une pilule.
class PiluleTemps extends StatelessWidget {
  const PiluleTemps({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    return ValueListenableBuilder<int>(
      valueListenable: CompteARebours.instance.secondesRestantes,
      builder: (context, secondes, _) {
        final urgent = secondes <= 10;
        return Center(
          child: Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: urgent
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: c.couleurSecondaireA),
            ),
            child: Text(
              '$secondes s',
              style: _mono(
                12.5,
                urgent ? c.authButtonDisabled : c.couleurSecondaireA,
                espacement: 0.5,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Légende des états de siège (libre, ma place, prise, réservée à la compagnie).
class LegendePlaces extends StatelessWidget {
  const LegendePlaces({
    super.key,
    required this.libre,
    required this.maPlace,
    required this.prise,
    required this.reservee,
  });

  final Color libre;
  final Color maPlace;
  final Color prise;
  final Color reservee;

  Widget _item(Color couleur, String libelle) {
    final c = Config.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: couleur,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: c.homeTextPrimary.withValues(alpha: 0.12)),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          libelle,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: c.homeTextPrimary.withValues(alpha: 0.75),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 6,
        children: [
          _item(libre, 'Libre'),
          _item(maPlace, 'Ma place'),
          _item(prise, 'Prise'),
          _item(reservee, 'Réservée'),
        ],
      ),
    );
  }
}

/// Barre du bas : places choisies, total et bouton Valider.
class RecapSelection extends StatelessWidget {
  const RecapSelection({
    super.key,
    required this.places,
    required this.prixUnitaire,
    required this.couleurBouton,
    required this.couleurTexteBouton,
    required this.onValider,
  });

  final List<int> places;
  final int prixUnitaire;
  final Color couleurBouton;
  final Color couleurTexteBouton;
  final VoidCallback onValider;

  static String _prix(int valeur) => valeur.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]} ',
  );

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    final n = places.length;
    final resume = n == 0
        ? 'AUCUNE PLACE'
        : '$n PLACE${n > 1 ? 'S' : ''} · N° ${places.join(', ')}';
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: c.homeCardBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: c.homeTextPrimary.withValues(alpha: 0.10),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      resume,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _mono(
                        9,
                        c.homeTextPrimary.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_prix(prixUnitaire * n)} FCFA',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: c.homeTextPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: onValider,
                style: ElevatedButton.styleFrom(
                  backgroundColor: couleurBouton,
                  foregroundColor: couleurTexteBouton,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  'Valider',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: couleurTexteBouton,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
