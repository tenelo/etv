import 'dart:async';

import 'package:flutter/material.dart';
import 'package:etv/config/config.dart';

/// Compte à rebours unique du parcours de réservation :
/// choix des places → Tickets → récapitulatif (Reservation).
///
/// Il démarre sur l'écran de choix des places et continue sur les écrans
/// suivants. Il est basé sur une heure de fin (et non sur un nombre de
/// « tics ») : le temps restant reste juste même si l'application passe en
/// arrière-plan ou si un tic est retardé.
///
/// À zéro, quel que soit l'écran affiché ([expirer]) :
///  1. l'écran de choix libère les places et coupe le socket (rappel
///     `surExpiration` fourni à [demarrer]) ;
///  2. tout le parcours est fermé jusqu'à l'écran d'avant le choix des places ;
///  3. un dialogue « Temps écoulé » est affiché.
class CompteARebours {
  CompteARebours._();

  static final CompteARebours instance = CompteARebours._();

  /// Secondes restantes, écoutables par l'affichage (AppBar).
  final ValueNotifier<int> secondesRestantes = ValueNotifier<int>(0);

  DateTime? _fin;
  Timer? _tic;
  bool _enExpiration = false;

  // Fournis par l'écran de choix des places au démarrage.
  Object? _proprietaire;
  VoidCallback? _surExpiration;
  NavigatorState? _navigateur;
  Route<dynamic>? _routeChoix;

  /// Vrai tant qu'un compte à rebours est en cours.
  bool get actif => _fin != null;

  /// Vrai si le temps est écoulé (ou s'il n'y a pas de compte en cours).
  bool get estEcoule => _fin == null || _calculerRestant() <= 0;

  /// Démarre (ou redémarre) le compte à rebours depuis l'écran de choix.
  ///
  /// [proprietaire] : l'état de l'écran de choix (sert à [arreterPour]).
  /// [routeChoix] : la route de l'écran de choix ; à l'expiration, tout ce
  /// qui est au-dessus, puis elle-même, est fermé.
  /// [surExpiration] : libère les places et coupe le socket.
  void demarrer({
    required int secondes,
    required Object proprietaire,
    required NavigatorState navigateur,
    required Route<dynamic> routeChoix,
    required VoidCallback surExpiration,
  }) {
    _tic?.cancel();
    _enExpiration = false;
    _proprietaire = proprietaire;
    _navigateur = navigateur;
    _routeChoix = routeChoix;
    _surExpiration = surExpiration;
    _fin = DateTime.now().add(Duration(seconds: secondes));
    secondesRestantes.value = secondes;
    // Tic toutes les 500 ms : l'affichage ne saute pas de seconde même si
    // un tic est un peu en retard ; la valeur vient toujours de [_fin].
    _tic = Timer.periodic(const Duration(milliseconds: 500), (_) => _actualiser());
  }

  /// Garantit qu'il reste au moins [secondes] secondes (passage à Tickets).
  void garantirAuMoins(int secondes) {
    if (_fin == null) return;
    final minimum = DateTime.now().add(Duration(seconds: secondes));
    if (_fin!.isBefore(minimum)) {
      _fin = minimum;
      secondesRestantes.value = secondes;
    }
  }

  /// Arrête le compte à rebours sans rien libérer (réservation réussie).
  void arreter() => _reinitialiser();

  /// Arrête le compte à rebours si [proprietaire] est l'écran qui l'a
  /// démarré (l'écran de choix est fermé normalement : il libère lui-même
  /// ses places dans son dispose()).
  void arreterPour(Object proprietaire) {
    if (identical(_proprietaire, proprietaire) && !_enExpiration) {
      _reinitialiser();
    }
  }

  /// Déclenche l'expiration immédiatement (temps écoulé, ou réponse
  /// 'places_expirees' du serveur).
  Future<void> expirer() async {
    if (_enExpiration || _fin == null) return;
    _enExpiration = true;

    final liberer = _surExpiration;
    final navigateur = _navigateur;
    final routeChoix = _routeChoix;
    _reinitialiser();
    _enExpiration = true; // _reinitialiser() le remet à false

    // 1. Libérer les places (même payload qu'avant) et couper le socket.
    try {
      liberer?.call();
    } catch (_) {
      // L'expiration doit aller au bout même si la libération échoue : le
      // serveur libère de toute façon les places à la déconnexion.
    }

    // 2. Fermer tout le parcours jusqu'à l'écran d'avant le choix des places.
    if (navigateur != null && navigateur.mounted && routeChoix != null) {
      if (routeChoix.isActive) {
        navigateur.popUntil((route) => route == routeChoix);
        if (routeChoix.isCurrent) navigateur.pop();
      }

      // 3. Prévenir l'utilisateur.
      if (navigateur.mounted) {
        await afficherDialogueTempsEcoule(navigateur.context);
      }
    }
    _enExpiration = false;
  }

  int _calculerRestant() {
    if (_fin == null) return 0;
    final ms = _fin!.difference(DateTime.now()).inMilliseconds;
    if (ms <= 0) return 0;
    return (ms / 1000).ceil();
  }

  void _actualiser() {
    final restant = _calculerRestant();
    secondesRestantes.value = restant;
    if (restant <= 0) expirer();
  }

  void _reinitialiser() {
    _tic?.cancel();
    _tic = null;
    _fin = null;
    _proprietaire = null;
    _surExpiration = null;
    _navigateur = null;
    _routeChoix = null;
    _enExpiration = false;
  }
}

/// Temps restant du parcours de réservation, pour l'AppBar de Tickets et du
/// récapitulatif. Rouge sous 10 s.
class TempsRestant extends StatelessWidget {
  const TempsRestant({
    super.key,
    required this.couleur,
    required this.couleurUrgente,
  });

  /// Couleur normale du texte.
  final Color couleur;

  /// Couleur sous 10 s (rouge).
  final Color couleurUrgente;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: CompteARebours.instance.secondesRestantes,
      builder: (context, secondes, _) {
        if (!CompteARebours.instance.actif) return const SizedBox.shrink();
        final urgent = secondes <= 10;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(
            child: Text(
              '$secondes s',
              style: TextStyle(
                color: urgent ? couleurUrgente : couleur,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Dialogue affiché après l'expiration, une fois le parcours refermé
/// (même design que MVST, couleurs ETV).
Future<void> afficherDialogueTempsEcoule(BuildContext context) {
  final c = Config.colors;
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) => Dialog(
      backgroundColor: c.homeCardBackground,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: c.couleurSecondaireA.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.timer_off_outlined,
                color: c.couleurSecondaireA,
                size: 32,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Temps écoulé',
              style: TextStyle(
                color: c.homeTextPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Vos places ont été libérées.\nVeuillez recommencer votre sélection.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: c.homeTextPrimary.withValues(alpha: 0.7),
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: c.homeButtonPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Choisir à nouveau',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
