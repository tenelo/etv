import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:etv/bloc/bloc.dart';
import 'package:etv/bloc/event.dart';
import 'package:etv/config/config.dart';
import 'package:etv/authentification/connection.dart';
import 'package:etv/mes_services/auth_service.dart';
import 'package:etv/profil/profil.dart';
import 'package:etv/screens/accueil.dart';
import 'package:etv/screens/annonces_screen.dart';
import 'package:etv/screens/conditionsDutilisation.dart';
import 'package:etv/screens/infos.dart';
import 'package:etv/screens/mestickets.dart';
import 'package:etv/screens/suggestions.dart';
import 'package:etv/screens/tableauDesTickets.dart';
import 'package:etv/services/api_client.dart';
import 'package:etv/services/version_check.dart';
import 'dart:convert';

// ════════════════════════════════════════════════════════════════════════════
class Home extends StatefulWidget {
  const Home({super.key, this.ongletInitial = 0});
  final int ongletInitial;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  AppUser? _currentUser;
  String _nomUtilisateur = '';
  String _prenomsUtilisateur = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) VersionCheck.verifier(context);
    });
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.ongletInitial.clamp(0, 3),
    );
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    Config.styleAccueil.addListener(_surStyleAccueil);
    BlocProvider.of<BlocCompteur>(context).add(EventInitialise());

    // Source de vérité : le token/idUtilisateur Laravel (AuthService).
    // Repli sur la session Firebase tant que le flux PIN (pin_unlock.dart)
    // et le routage de démarrage (main.dart) n'ont pas migré dessus.
    final utilisateurConnecte = AuthService.getUtilisateur();
    if (utilisateurConnecte != null) {
      _currentUser = utilisateurConnecte;
      _chargerNomEtPrenoms(utilisateurConnecte.uid);
    } else {
      FirebaseAuth.instance.authStateChanges().listen((User? user) {
        if (mounted) {
          setState(
            () => _currentUser = user != null
                ? AppUser(uid: user.uid, displayName: user.displayName)
                : null,
          );
          if (user != null) _chargerNomEtPrenoms(user.uid);
        }
      });
    }
  }

  Future<void> _chargerNomEtPrenoms(String uid) async {
    try {
      final res = await ApiClient.instance.post(
        'verifierUtilisateur.php',
        body: {'idUtilisateur': uid},
        timeout: const Duration(seconds: 10),
      );
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data['success'] == true && mounted) {
          setState(() {
            _nomUtilisateur = data['nom'] ?? '';
            _prenomsUtilisateur = data['prenoms'] ?? '';
          });
        }
      }
    } catch (_) {}
  }

  void _ouvrirProfil() {
    if (AuthService.estConnecte()) {
      final u = AuthService.getUtilisateur()!;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              Profil(idUtilisateur: u.uid, userProfil: u.displayName ?? ''),
        ),
      );
    } else {
      AuthService.afficherSnackNonConnecte(context);
    }
  }

  void _surStyleAccueil() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    Config.styleAccueil.removeListener(_surStyleAccueil);
    _tabController.dispose();
    super.dispose();
  }

  /// Premier prénom de l'utilisateur pour « BONJOUR, … » (sinon le nom).
  String? _prenomAffiche() {
    if (_currentUser == null) return null;
    final p = _prenomsUtilisateur.trim();
    if (p.isNotEmpty) return p.split(RegExp(r'\s+')).first;
    final n = _nomUtilisateur.trim();
    return n.isNotEmpty ? n : null;
  }

  String _initiales() {
    final n = _nomUtilisateur.isNotEmpty
        ? _nomUtilisateur[0].toUpperCase()
        : '';
    final p = _prenomsUtilisateur.isNotEmpty
        ? _prenomsUtilisateur[0].toUpperCase()
        : '';
    if (n.isNotEmpty && p.isNotEmpty) return '$n$p';
    if (n.isNotEmpty) return n;
    final dn = _currentUser?.displayName?.trim();
    if (dn != null && dn.isNotEmpty) {
      final parts = dn.split(RegExp(r'\s+'));
      if (parts.length >= 2) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return parts[0][0].toUpperCase();
    }
    return 'U';
  }

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        return Scaffold(
          backgroundColor: _tabController.index == 0
              ? (Config.accueilClair(context)
                    ? c.rosePale
                    : CouleursEcranSombre.fond)
              : c.homeBackground,
          // L'onglet Accueil (écran sombre / écran clair) porte son propre en-tete.
          appBar: _tabController.index == 0 ? null : _buildAppBar(context),
          drawer: _buildDrawer(context),
          body: TabBarView(
            controller: _tabController,
            children: [
              Accueil(
                initiales: _currentUser != null ? _initiales() : null,
                onProfil: _ouvrirProfil,
                nom: _prenomAffiche(),
              ),
              _currentUser != null
                  ? MesTickets(idUtilisateur: _currentUser!.uid)
                  : const Login(),
              _currentUser != null
                  ? TableauDeTickets(idUtilisateur: _currentUser!.uid)
                  : const Login(),
              Informations(),
            ],
          ),
          bottomNavigationBar: _buildBottomNav(context),
          // Barre flottante (onglet Accueil, 2 thèmes) : l'écran défile
          // sous la barre. Pour revenir en arrière : supprimer cette ligne.
          extendBody: _tabController.index == 0,
        );
      },
    );
  }

  // ── AppBar ───────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final c = Config.colors;
    return AppBar(
      backgroundColor: c.authButtonDisabled,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: Icon(Icons.menu_rounded, color: c.homeAccent),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: Text(
        'ETV',
        style: TextStyle(
          color: c.homeBandeauBorder,
          fontFamily: 'Lobster',
          letterSpacing: 0.5,
        ),
      ),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: GestureDetector(
            onTap: _ouvrirProfil,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: c.homeAccent.withValues(alpha: 0.70),
                  width: 1.0,
                ),
              ),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: c.homeBandeauBorder.withValues(alpha: 0.20),
                child: _currentUser != null
                    ? Text(
                        _initiales(),
                        style: TextStyle(
                          fontFamily: 'Lobster',
                          color: c.couleurInitiales,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      )
                    : Icon(
                        Icons.person_outline,
                        color: c.homeButtonPrimary,
                        size: 19,
                      ),
              ),
            ),
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(
          height: 1,
          thickness: 1,
          color: c.homeTextPrimary.withValues(alpha: 0.07),
        ),
      ),
    );
  }

  // ── Bottom nav (écran sombre / écran clair) ───────────────────────────────────────────
  Widget _buildBottomNav(BuildContext context) {
    final clair = Config.accueilClair(context);
    return Container(
      // Bande transparente sur l'accueil (barre flottante, 2 thèmes).
      color: clair || _tabController.index == 0
          ? Colors.transparent
          : CouleursEcranSombre.fond,
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
      child: SafeArea(
        top: false,
        child: clair
            ? ValueListenableBuilder<bool>(
                valueListenable: accueilVip,
                builder: (context, vip, _) => NavigationEcranClair(
                  indexActif: _tabController.index,
                  vip: vip,
                  onTap: (i) => _tabController.animateTo(i),
                ),
              )
            : ValueListenableBuilder<bool>(
                valueListenable: accueilVip,
                builder: (context, vip, _) => NavigationEcranSombre(
                  indexActif: _tabController.index,
                  vip: vip,
                  onTap: (i) => _tabController.animateTo(i),
                ),
              ),
      ),
    );
  }

  // ── Drawer ────────────────────────────────────────────────────────────────
  Widget _buildDrawer(BuildContext context) {
    final c = Config.colors;
    // Thème clair : drawer blanc, textes foncés, touches bordeaux.
    // Thème sombre : fond presque noir (comme l'accueil), touches or.
    final clair = Config.accueilClair(context);
    final accentLogo = clair ? c.rougeBordeau2B : CouleursEcranSombre.or;
    final separateur = clair
        ? Colors.black.withValues(alpha: 0.08)
        : Colors.white.withValues(alpha: 0.08);
    return Drawer(
      backgroundColor: clair ? Colors.white : CouleursEcranSombre.fond,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // Supprime la ligne blanche que DrawerHeader ajoute
                // automatiquement en bas (on garde notre ligne discrète).
                Theme(
                  data: Theme.of(context).copyWith(
                    dividerTheme: const DividerThemeData(
                      color: Colors.transparent,
                    ),
                  ),
                  child: DrawerHeader(
                    decoration: clair
                        ? BoxDecoration(
                            color: c.rosePale,
                            border: Border(
                              bottom: BorderSide(color: separateur),
                            ),
                          )
                        : BoxDecoration(
                            // Lueur bordeaux discrète, comme en haut de l'accueil.
                            gradient: RadialGradient(
                              center: Alignment.topCenter,
                              radius: 1.2,
                              colors: [
                                CouleursEcranSombre.rouge.withValues(
                                  alpha: 0.35,
                                ),
                                CouleursEcranSombre.fond,
                              ],
                            ),
                            border: Border(
                              bottom: BorderSide(color: separateur),
                            ),
                          ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: accentLogo, width: 1.5),
                              color: clair
                                  ? Colors.white
                                  : CouleursEcranSombre.surfaceBouton,
                            ),
                            child: Center(
                              child: Text(
                                'ETV',
                                style: TextStyle(
                                  color: accentLogo,
                                  fontSize: 18,
                                  fontFamily: 'Lobster',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'ESIF Transport Voyage',
                            style: TextStyle(
                              color: clair
                                  ? CouleursEcranClair.or
                                  : CouleursEcranSombre.or,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _buildDrawerItem(
                  icon: Icons.perm_identity_outlined,
                  label: 'Profil',
                  onTap: () {
                    if (AuthService.estConnecte()) {
                      final u = AuthService.getUtilisateur()!;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => Profil(
                            idUtilisateur: u.uid,
                            userProfil: u.displayName ?? '',
                          ),
                        ),
                      );
                    } else {
                      Navigator.pop(context);
                      AuthService.afficherSnackNonConnecte(context);
                    }
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.notification_add_outlined,
                  label: 'Notification',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AnnoncesScreen()),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.receipt_long_outlined,
                  label: 'Termes et Conditions',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ConditionsDUtilisation(),
                      ),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.lightbulb_outlined,
                  label: 'Suggestions',
                  onTap: () async {
                    if (AuthService.estConnecte()) {
                      final uid = AuthService.getUid()!;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => Suggestions(idUtilisateur: uid),
                        ),
                      );
                    } else {
                      Navigator.pop(context);
                      AuthService.afficherSnackNonConnecte(context);
                    }
                  },
                ),
                _buildThemeSelector(context),
                Divider(color: separateur, thickness: 1),
                _buildDrawerItem(
                  icon: _currentUser != null
                      ? Icons.power_settings_new
                      : Icons.login_rounded,
                  label: _currentUser != null ? 'Déconnexion' : 'Se connecter',
                  onTap: _currentUser != null
                      ? () => _deconnexion(context)
                      : () {
                          Navigator.pop(context);
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => const Login()),
                          );
                        },
                  isDestructive: _currentUser != null,
                ),
              ],
            ),
          ),
          Divider(color: separateur, thickness: 1),
          _buildDrawerItem(
            icon: Icons.info_outlined,
            label: 'À propos du développeur',
            onTap: () {},
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // Thème : Sombre / Clair (défaut) / Auto (suit le téléphone).
  Widget _buildThemeSelector(BuildContext context) {
    final clair = Config.accueilClair(context);
    final couleurs = Config.colors;
    // Couleurs des pastilles selon le thème.
    final texteInactif = clair
        ? CouleursEcranClair.texte
        : CouleursEcranSombre.texteDoux;
    final fondActif = clair ? couleurs.rougeBordeau2B : CouleursEcranSombre.or;
    final texteActif = clair ? Colors.white : CouleursEcranSombre.texteSurOr;
    const choix = [
      (StyleAccueil.sombre, 'Sombre', Icons.dark_mode_outlined),
      (StyleAccueil.clair, 'Clair', Icons.light_mode_outlined),
      (StyleAccueil.auto, 'Auto', Icons.brightness_auto_outlined),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Thème',
            style: TextStyle(
              color: clair
                  ? CouleursEcranClair.texteDoux
                  : Colors.white.withValues(alpha: 0.5),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: choix.map((c) {
              final actif = Config.styleAccueil.value == c.$1;
              return GestureDetector(
                onTap: () {
                  Config.sauvegarderStyleAccueil(c.$1);
                  Navigator.pop(context);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: actif
                        ? fondActif
                        : (clair
                              ? Colors.transparent
                              : Colors.white.withValues(alpha: 0.04)),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: actif
                          ? fondActif
                          : (clair
                                ? Colors.black.withValues(alpha: 0.15)
                                : Colors.white.withValues(alpha: 0.12)),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        c.$3,
                        size: 14,
                        color: actif ? texteActif : texteInactif,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        c.$2,
                        style: TextStyle(
                          color: actif ? texteActif : texteInactif,
                          fontSize: 11,
                          fontWeight: actif
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final clair = Config.accueilClair(context);
    final c = Config.colors;
    // Thème clair : icônes bordeaux, libellés foncés.
    final Color couleurIcone;
    final Color couleurTexte;
    if (isDestructive) {
      couleurIcone = clair ? c.rougeVif : CouleursEcranSombre.rougeClair;
      couleurTexte = couleurIcone;
    } else if (clair) {
      couleurIcone = c.rougeBordeau2B;
      couleurTexte = CouleursEcranClair.texte;
    } else {
      // Thème sombre : icônes rose (comme DÉPART / DESTINATION), libellés clairs.
      couleurIcone = c.rougeRose;
      couleurTexte = CouleursEcranSombre.texteDoux;
    }
    return ListTile(
      leading: Icon(icon, color: couleurIcone, size: 22),
      title: Text(
        label,
        style: TextStyle(
          color: couleurTexte,
          fontFamily: 'Lobster',
          fontSize: 15,
        ),
      ),
      onTap: onTap,
    );
  }
}

void _deconnexion(BuildContext context) async {
  await AuthService.deconnexion();
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const Login()),
    (route) => false,
  );
}
