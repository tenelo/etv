import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:etv/config/config.dart';
import 'package:etv/config/responsive.dart';
import 'package:etv/models/clavier_numerique.dart';
import 'package:etv/screens/home.dart';

class PinCreation extends StatefulWidget {
  final Future<void> Function(String pin) onPinConfirmed;

  const PinCreation({super.key, required this.onPinConfirmed});

  @override
  State<PinCreation> createState() => _PinCreationState();
}

class _PinCreationState extends State<PinCreation> {
  String _pin = '';
  String _pinConfirmation = '';
  bool _confirmStep = false;
  bool _isLoading = false;
  String? _erreur;

  void _onChiffre(String chiffre) {
    setState(() => _erreur = null);
    if (_confirmStep) {
      if (_pinConfirmation.length >= 4) return;
      _pinConfirmation += chiffre;
      if (_pinConfirmation.length == 4) _validerConfirmation();
    } else {
      if (_pin.length >= 4) return;
      _pin += chiffre;
      if (_pin.length == 4) setState(() => _confirmStep = true);
    }
    setState(() {});
  }

  void _onSupprimer() {
    setState(() {
      _erreur = null;
      if (_confirmStep) {
        if (_pinConfirmation.isEmpty) {
          _confirmStep = false;
        } else {
          _pinConfirmation = _pinConfirmation.substring(
            0,
            _pinConfirmation.length - 1,
          );
        }
      } else {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
      }
    });
  }

  Future<void> _validerConfirmation() async {
    if (_pin != _pinConfirmation) {
      setState(() {
        _erreur = 'Le Code Secret ne correspond pas. Réessayez.';
        _pinConfirmation = '';
        _confirmStep = false;
        _pin = '';
      });
      return;
    }
    setState(() => _isLoading = true);
    try {
      await widget.onPinConfirmed(_pin);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _erreur = _messageErreur(e);
        _pin = '';
        _pinConfirmation = '';
        _confirmStep = false;
      });
      return;
    }
    if (!mounted) return;

    const storage = FlutterSecureStorage();
    await storage.write(
      key: 'last_unlock_time',
      value: DateTime.now().millisecondsSinceEpoch.toString(),
    );

    final auth = LocalAuthentication();
    final bioDispo = await auth.canCheckBiometrics;
    if (!mounted) return;

    if (bioDispo) {
      final activer = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _DialogBiometrie(colors: Config.colors),
      );
      if (activer == true && mounted) {
        await storage.write(key: 'biometric_enabled', value: 'true');
      }
    }

    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const Home()),
        (route) => false,
      );
    }
  }

  String _messageErreur(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'Un compte existe déjà pour ce numéro. Veuillez vous connecter.';
        case 'weak-password':
          return 'Code Secret trop faible. Choisissez-en un autre.';
        case 'network-request-failed':
          return 'Erreur réseau. Vérifiez votre connexion.';
        default:
          return 'Erreur lors de la création du compte. Réessayez.';
      }
    }
    return 'Une erreur est survenue. Réessayez.';
  }

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    final pinCourant = _confirmStep ? _pinConfirmation : _pin;

    return Scaffold(
      backgroundColor: c.authBackground,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: ResponsiveBuilder(
          builder: (context, r) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: r.height),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: r.h(0.07)),
                  _Logo(colors: c, r: r),
                  SizedBox(height: r.h(0.04)),
                  Text(
                    _confirmStep
                        ? 'Confirmez votre Code Secret'
                        : 'Créez votre Code Secret',
                    style: TextStyle(
                      color: c.authTextPrimary,
                      fontSize: r.sp(21, min: 17, max: 25),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _confirmStep
                        ? 'Saisissez à nouveau votre Code Secret'
                        : 'Choisissez un code à 4 chiffres',
                    style: TextStyle(
                      color: c.authTextSecondary,
                      fontSize: r.sp(12, min: 10, max: 14),
                    ),
                  ),
                  SizedBox(height: r.h(0.05)),
                  _PinDots(
                    longueur: pinCourant.length,
                    erreur: _erreur != null,
                    colors: c,
                  ),
                  if (_erreur != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      _erreur!,
                      style: const TextStyle(color: Colors.red, fontSize: 13),
                    ),
                  ],
                  SizedBox(height: r.h(0.05)),
                  if (_isLoading)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 40),
                      child: CircularProgressIndicator(color: c.authAccent),
                    )
                  else
                    ClavierNumerique(
                      onChiffre: _onChiffre,
                      onSupprimer: _onSupprimer,
                      colors: c,
                      sw: r.width,
                    ),
                  SizedBox(height: r.h(0.04)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Dialog activation biométrie ──────────────────────────────────────────────

class _DialogBiometrie extends StatelessWidget {
  final dynamic colors;
  const _DialogBiometrie({required this.colors});

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return AlertDialog(
      backgroundColor: c.authCardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Column(
        children: [
          Icon(Icons.fingerprint, color: c.authAccent, size: 48),
          const SizedBox(height: 12),
          Text(
            'Activer l\'empreinte ?',
            style: TextStyle(
              color: c.authTextPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
      content: Text(
        'Déverrouillez l\'app plus rapidement avec votre empreinte digitale.',
        textAlign: TextAlign.center,
        style: TextStyle(color: c.authTextSecondary, fontSize: 13),
      ),
      actionsAlignment: MainAxisAlignment.spaceEvenly,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            'Non merci',
            style: TextStyle(color: c.authTextSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: c.authAccent,
            foregroundColor: c.authBackground,
          ),
          child: const Text(
            'Activer',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

// ── Widgets partagés ──────────────────────────────────────────────────────────

class _Logo extends StatelessWidget {
  final dynamic colors;
  final Responsive r;
  const _Logo({required this.colors, required this.r});

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return Container(
      width: r.w(0.20),
      height: r.w(0.20),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: c.authAccent, width: 2),
        color: c.authCardBackground,
      ),
      child: Center(
        child: Text(
          'ETV',
          style: TextStyle(
            color: c.authAccent,
            fontSize: r.sp(16, min: 13, max: 19),
            fontFamily: 'Lobster',
          ),
        ),
      ),
    );
  }
}

class _PinDots extends StatelessWidget {
  final int longueur;
  final bool erreur;
  final dynamic colors;
  const _PinDots({
    required this.longueur,
    required this.erreur,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (i) {
        final rempli = i < longueur;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: rempli ? c.authAccent : Colors.transparent,
            border: Border.all(
              color: erreur ? Colors.red : c.authAccent,
              width: 2,
            ),
          ),
        );
      }),
    );
  }
}
