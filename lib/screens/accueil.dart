import 'dart:convert';
import 'dart:math' as math;

import 'package:etv/authentification/connection.dart';
import 'package:etv/mes_services/auth_service.dart';
import 'package:etv/mes_services/mesFonctions.dart';
import 'package:etv/models/models.dart';
import 'package:etv/config/app_colors.dart';
import 'package:etv/config/config.dart';
import 'package:etv/screens/annonces_screen.dart';
import 'package:etv/screens/commande.dart';
import 'package:etv/services/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:intl/intl.dart';

/// Raccourci vers la palette ETV, utilisable partout dans ce fichier :
/// `c.rougeBordeau`, `c.rosePale`, `c.rougeVif`…
AppColors get c => Config.colors;

/// Vrai quand l'onglet VIP est sélectionné sur l'accueil
/// (utilisé par la barre de navigation du bas, construite dans home.dart).
final ValueNotifier<bool> accueilVip = ValueNotifier<bool>(false);

class Accueil extends StatefulWidget {
  const Accueil({super.key, this.initiales, this.onProfil, this.nom});

  /// Initiales de l'utilisateur connecté (null = non connecté).
  final String? initiales;
  final VoidCallback? onProfil;

  /// Prénom affiché dans « BONJOUR, … » (null = « VOYAGEUR »).
  final String? nom;

  @override
  State<Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<Accueil> {
  List<Map<String, String>> _lignesVip = [];
  List<Map<String, String>> _lignesStd = [];

  // 'standard' | 'vip'
  String _typeVoyage = 'standard';

  String? heureSelectionne;
  List<String> listeHeures = [];

  String? departSelectionne;
  String? destinationSelectionnee;
  DateTime? _dateSelectionnee;
  late DateTime _premiereDate;
  late DateTime _derniereDate;
  bool _isLoading = false;

  bool get _isVip => _typeVoyage == 'vip';

  List<Map<String, String>> get _lignes => _isVip ? _lignesVip : _lignesStd;

  List<String> get listeDeparts =>
      _lignes.map((l) => l['depart']!).toSet().toList();

  List<String> get listeDestinations => departSelectionne == null
      ? []
      : _lignes
            .where((l) => l['depart'] == departSelectionne)
            .map((l) => l['destination']!)
            .toSet()
            .toList();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _premiereDate = DateTime.utc(now.year, now.month, now.day + 1);
    _derniereDate = DateTime.utc(now.year, now.month, now.day + 6); // fallback
    chargerLesListes();
  }

  void chargerLesListes() {
    _chargerLignes();
    _chargerHeures();
    _chargerNbJours();
  }

  // Lignes standard et VIP (meme appel que l'accueil MVST)
  Future<void> _chargerLignes() async {
    try {
      final res = await ApiClient.instance.get(
        'api_lignes.php?type=all',
        timeout: const Duration(seconds: 10),
      );
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data['success'] == true && mounted) {
          final lignes = List<Map<String, dynamic>>.from(data['lignes']);
          setState(() {
            _lignesStd = lignes
                .where((l) => l['type'] == 'standard')
                .map(
                  (l) => {
                    'depart': l['depart'].toString(),
                    'destination': l['destination'].toString(),
                  },
                )
                .toList();
            _lignesVip = lignes
                .where((l) => l['type'] == 'vip')
                .map(
                  (l) => {
                    'depart': l['depart'].toString(),
                    'destination': l['destination'].toString(),
                  },
                )
                .toList();
          });
        }
      }
    } catch (_) {}
  }

  // Heures de depart du type de voyage choisi (meme appel que Commande)
  Future<void> _chargerHeures() async {
    final type = _typeVoyage;
    try {
      final response = await ApiClient.instance.post(
        'recuperationHeure.php',
        body: {'type': type},
        timeout: const Duration(seconds: 10),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['heures'] != null) {
          final List<String> heures = List<String>.from(
            data['heures'].map(
              (heure) => formaterHeure(heure['heure'] as String),
            ),
          );
          heures.sort(
            (a, b) => _heureEnMinutes(a).compareTo(_heureEnMinutes(b)),
          );
          // Reponse ignoree si le type a change entre-temps
          if (mounted && type == _typeVoyage) {
            setState(() => listeHeures = heures);
          }
        }
      }
    } catch (_) {}
  }

  int _heureEnMinutes(String heure) {
    final parts = heure.split(':');
    final int h = int.tryParse(parts[0]) ?? 0;
    final int m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return h * 60 + m;
  }

  // Nombre de jours ouverts a la reservation (meme appel que Commande)
  Future<void> _chargerNbJours() async {
    try {
      final response = await ApiClient.instance.post(
        'datesDisponibles.php',
        body: {'action': 'lire'},
        timeout: const Duration(seconds: 8),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && mounted) {
          final nbJours = (data['nbJours'] as num?)?.toInt() ?? 6;
          final now = DateTime.now();
          setState(() {
            _derniereDate = DateTime.utc(
              now.year,
              now.month,
              now.day + nbJours,
            );
          });
        }
      }
    } catch (_) {
      // Fallback deja initialise a +6 dans initState
    }
  }

  void _changerType(String type) {
    if (type == _typeVoyage) return;
    setState(() {
      _typeVoyage = type;
      departSelectionne = null;
      destinationSelectionnee = null;
      heureSelectionne = null;
      listeHeures = [];
    });
    accueilVip.value = type == 'vip';
    _chargerHeures();
  }

  void _showRestrictedDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.warning, color: Colors.orange),
            SizedBox(width: 8),
            Text(
              'Alerte',
              style: TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: const Text(
          'Votre profil est soumis à une restriction,\nveuillez contacter l\'administrateur ETV Mobile.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'OK',
              style: TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Meme enchainement que _reserver() de l'accueil MVST, avec en plus la date
  // et l'heure choisies ici, transmises a l'ecran Commande.
  Future<void> _reserver() async {
    if (departSelectionne == null || destinationSelectionnee == null) return;
    if (_dateSelectionnee == null || heureSelectionne == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez choisir la date et l\'heure de départ.'),
        ),
      );
      return;
    }
    if (!AuthService.estConnecte()) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const Login()),
      );
      return;
    }

    final String depart = departSelectionne!;
    final String destination = destinationSelectionnee!;
    final String type = _typeVoyage;
    final DateTime date = _dateSelectionnee!;
    final String heure = heureSelectionne!;

    setState(() => _isLoading = true);
    try {
      final uid = AuthService.getUid()!;
      final userRes = await ApiClient.instance.post(
        'verifierUtilisateur.php',
        body: {'idUtilisateur': uid},
        timeout: const Duration(seconds: 10),
      );
      if (userRes.statusCode != 200 || !mounted) return;
      final userData = json.decode(userRes.body);
      if (userData['success'] == false) return;
      if ((userData['points'] ?? 0) == 0) {
        if (mounted) _showRestrictedDialog();
        return;
      }

      final prixRes = await ApiClient.instance.post(
        'getPrixDesTickets.php',
        body: {'type': type},
        timeout: const Duration(seconds: 10),
      );
      if (prixRes.statusCode != 200 || !mounted) return;
      final prixData = json.decode(prixRes.body);
      if (prixData['success'] != true) return;
      prixDesBillets.clear();
      for (final item in List<Map<String, dynamic>>.from(prixData['heures'])) {
        prixDesBillets[item['axe']] = item['prix'];
      }
      final prix = prixDesBillets['$depart $destination'];
      if (prix == null) throw Exception('Prix non trouvé');
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Commande(
            idUtilisateur: uid,
            nom: userData['nom'] ?? '',
            prenoms: userData['prenoms'] ?? '',
            telephone: userData['telephone'] ?? '',
            prixDuBillet: prix,
            depart: depart,
            destination: destination,
            typeVoyage: type,
            ongletOrigine: 0,
            dateInitiale: date,
            heureInitiale: heure,
          ),
        ),
      ).then((_) {
        if (mounted) _viderSelections();
      });
    } catch (e) {
      if (mounted) afficherErreur(context, e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _viderSelections() {
    setState(() {
      departSelectionne = null;
      destinationSelectionnee = null;
      _dateSelectionnee = null;
      heureSelectionne = null;
    });
  }

  // ── Actions des écrans sombre et clair ─────────────────────────────────────────────

  Future<String?> _choisirVille(String titre, List<String> villes) {
    if (villes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucune ville disponible pour le moment.'),
        ),
      );
      return Future.value(null);
    }
    final clair = Config.accueilClair(context);
    final couleurTexte = clair
        ? CouleursEcranClair.texte
        : CouleursEcranSombre.texte;
    final couleurTexteDoux = clair
        ? CouleursEcranClair.texteDoux
        : CouleursEcranSombre.texteDoux;
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: clair
          ? CouleursEcranClair.surfaceBouton
          : CouleursEcranSombre.surfaceBouton,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.6,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  titre,
                  style: TextStyle(
                    color: couleurTexte,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: villes
                      .map(
                        (v) => ListTile(
                          leading: Icon(
                            Icons.place_outlined,
                            color: couleurTexteDoux,
                          ),
                          title: Text(v, style: TextStyle(color: couleurTexte)),
                          onTap: () => Navigator.pop(ctx, v),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _choisirDepart() async {
    final v = await _choisirVille('Ville de départ', listeDeparts);
    if (v == null || !mounted) return;
    setState(() {
      if (v != departSelectionne) destinationSelectionnee = null;
      departSelectionne = v;
    });
  }

  Future<void> _choisirDestination() async {
    if (departSelectionne == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choisissez d\'abord la ville de départ.'),
        ),
      );
      return;
    }
    final v = await _choisirVille('Destination', listeDestinations);
    if (v != null && mounted) setState(() => destinationSelectionnee = v);
  }

  void _inverser() {
    final dep = departSelectionne;
    final dest = destinationSelectionnee;
    if (dep == null || dest == null) return;
    final existe = _lignes.any(
      (l) => l['depart'] == dest && l['destination'] == dep,
    );
    if (!existe) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le trajet inverse n\'est pas desservi.')),
      );
      return;
    }
    setState(() {
      departSelectionne = dest;
      destinationSelectionnee = dep;
    });
  }

  Future<void> _choisirPlace() async {
    if (departSelectionne == null || destinationSelectionnee == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez choisir le départ et la destination.'),
        ),
      );
      return;
    }
    await _reserver();
  }

  @override
  Widget build(BuildContext context) {
    // Reconstruit l'écran quand l'apparence change dans le menu (Thème).
    return ValueListenableBuilder<StyleAccueil>(
      valueListenable: Config.styleAccueil,
      builder: (context, _, _) {
        if (Config.accueilClair(context)) {
          return EcranClair(
            vip: _isVip,
            depart: departSelectionne,
            destination: destinationSelectionnee,
            heure: heureSelectionne,
            date: _dateSelectionnee,
            premiereDate: _premiereDate,
            derniereDate: _derniereDate,
            chargement: _isLoading,
            afficherNavigation: false,
            onMenu: () => Scaffold.maybeOf(context)?.openDrawer(),
            onNotifications: _ouvrirAnnonces,
            initiales: widget.initiales,
            nom: widget.nom,
            onProfil: widget.onProfil,
            onVoirOffres: _ouvrirAnnonces,
            onClasseChangee: (vip) => _changerType(vip ? 'vip' : 'standard'),
            onChoisirDepart: _choisirDepart,
            onChoisirDestination: _choisirDestination,
            onInverser: _inverser,
            onDateChoisie: (d) => setState(() => _dateSelectionnee = d),
            onChoisirHeure: () => _showHeureDeDepart(context),
            onChoisirPlace: (_) => _choisirPlace(),
          );
        }
        return EcranSombre(
          vip: _isVip,
          depart: departSelectionne,
          destination: destinationSelectionnee,
          heure: heureSelectionne,
          date: _dateSelectionnee,
          premiereDate: _premiereDate,
          derniereDate: _derniereDate,
          chargement: _isLoading,
          afficherNavigation: false,
          onMenu: () => Scaffold.maybeOf(context)?.openDrawer(),
          onNotifications: _ouvrirAnnonces,
          initiales: widget.initiales,
          nom: widget.nom,
          onProfil: widget.onProfil,
          onVoirOffres: _ouvrirAnnonces,
          onClasseChangee: (vip) => _changerType(vip ? 'vip' : 'standard'),
          onChoisirDepart: _choisirDepart,
          onChoisirDestination: _choisirDestination,
          onInverser: _inverser,
          onDateChoisie: (d) => setState(() => _dateSelectionnee = d),
          onChoisirHeure: () => _showHeureDeDepart(context),
          onChoisirPlace: (_) => _choisirPlace(),
        );
      },
    );
  }

  void _ouvrirAnnonces() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AnnoncesScreen()),
    );
  }

  void _showHeureDeDepart(BuildContext context) async {
    if (listeHeures.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucune heure de départ disponible pour le moment.'),
        ),
      );
      return;
    }
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final Size size = overlay.size;
    final selectedHour = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        size.width / 2 - 100,
        size.height / 2 - 100,
        size.width / 2 + 100,
        size.height / 2 + 100,
      ),
      items: listeHeures
          .map((h) => PopupMenuItem<String>(value: h, child: Text(h)))
          .toList(),
    );
    if (selectedHour != null && mounted) {
      setState(() => heureSelectionne = selectedHour);
    }
  }
}

// ════════════════════════════════════════════════════════════════════════════
// ÉCRAN SOMBRE (défaut)
// ════════════════════════════════════════════════════════════════════════════

class CouleursEcranSombre {
  static const Color fond = Color(0xFF0D0B10);
  // static const Color fond = Colors
  //     .white;
  static const Color rouge = Color(0xFFC8102E);
  static const Color rougeClair = Color(0xFFFF5A6E);
  static const Color or = Color(0xFFF2A93B);
  static const Color texte = Color(0xFFF5F1EA);
  static const Color texteDoux = Color(0xFFB9B2BC);
  static const Color surfaceBouton = Color(0xFF1A161D);
  static const Color texteSurOr = Color(0xFF1A1206);
}

class EcranSombre extends StatefulWidget {
  const EcranSombre({
    super.key,
    this.vipParDefaut = false,
    this.vip,
    this.depart,
    this.destination,
    this.heure,
    this.date,
    this.premiereDate,
    this.derniereDate,
    this.chargement = false,
    this.afficherNavigation = true,
    this.onMenu,
    this.onNotifications,
    this.initiales,
    this.onProfil,
    this.nom,
    this.onChoisirDepart,
    this.onChoisirDestination,
    this.onInverser,
    this.onDateChoisie,
    this.onChoisirHeure,
    this.onClasseChangee,
    this.onChoisirPlace,
    this.onVoirOffres,
    this.onNavigation,
  });

  /// Classe affichée à l'ouverture (si [vip] n'est pas fourni).
  final bool vipParDefaut;

  /// Classe pilotée par le parent (null = gérée en interne).
  final bool? vip;

  /// Valeurs déjà choisies (null = texte d'invite).
  final String? depart;
  final String? destination;
  final String? heure;
  final DateTime? date;

  /// Première et dernière date réservables (par défaut : aujourd'hui → +1 an).
  final DateTime? premiereDate;
  final DateTime? derniereDate;

  /// Affiche un indicateur dans le bouton principal.
  final bool chargement;

  /// false quand la barre de navigation est fournie par la coque (Home).
  final bool afficherNavigation;

  final VoidCallback? onMenu;
  final VoidCallback? onNotifications;

  /// Initiales de l'utilisateur connecté (null = icône personne).
  final String? initiales;
  final VoidCallback? onProfil;

  /// Prénom affiché dans « BONJOUR, … » (null = « VOYAGEUR »).
  final String? nom;
  final VoidCallback? onChoisirDepart;
  final VoidCallback? onChoisirDestination;
  final VoidCallback? onInverser;
  final ValueChanged<DateTime>? onDateChoisie;
  final VoidCallback? onChoisirHeure;

  /// true = VIP, false = Standard.
  final ValueChanged<bool>? onClasseChangee;

  /// Reçoit true pour une place VIP, false pour une place standard.
  final ValueChanged<bool>? onChoisirPlace;
  final VoidCallback? onVoirOffres;

  /// 0 Accueil, 1 Tickets, 2 Historique, 3 Infos.
  final ValueChanged<int>? onNavigation;

  @override
  State<EcranSombre> createState() => _EcranSombreState();
}

class _EcranSombreState extends State<EcranSombre> {
  static const Color _fond = CouleursEcranSombre.fond;
  static const Color _rouge = CouleursEcranSombre.rouge;
  static const Color _rougeClair = CouleursEcranSombre.rougeClair;
  static const Color _or = CouleursEcranSombre.or;
  static const Color _texte = CouleursEcranSombre.texte;
  static const Color _texteDoux = CouleursEcranSombre.texteDoux;
  static const Color _surfaceBouton = CouleursEcranSombre.surfaceBouton;
  static const Color _texteSurOr = CouleursEcranSombre.texteSurOr;

  late bool _vipInterne;

  @override
  void initState() {
    super.initState();
    _vipInterne = widget.vipParDefaut;
  }

  bool get _vip => widget.vip ?? _vipInterne;

  Color get _accent => _vip ? _or : _rougeClair;
  Color get _pointRonds => _vip ? _or : c.rougeRose;

  DateTime get _premiere {
    // Jamais avant demain : pas de réservation pour le jour même.
    final n = DateTime.now();
    final demain = DateTime(n.year, n.month, n.day + 1);
    final p = widget.premiereDate;
    if (p == null) return demain;
    final premiere = DateTime(p.year, p.month, p.day);
    return premiere.isBefore(demain) ? demain : premiere;
  }

  DateTime get _derniere {
    final d =
        widget.derniereDate ?? DateTime.now().add(const Duration(days: 365));
    return DateTime(d.year, d.month, d.day);
  }

  static bool _memeJour(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Index de la pastille de date active (-1 = aucune).
  int get _dateIndex {
    final d = widget.date;
    if (d == null) return -1;
    if (_memeJour(d, _premiere)) return 0;
    if (_memeJour(d, _premiere.add(const Duration(days: 1)))) return 1;
    return 2;
  }

  TextStyle _monoEcranSombre(
    double taille,
    Color couleur, {
    double espacement = 1.5,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: taille,
    fontWeight: FontWeight.w500,
    letterSpacing: espacement,
    color: couleur,
  );
  TextStyle _monoDepDestEcranSombre(
    double taille,
    Color couleur, {
    double espacement = 1.5,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: taille,
    fontWeight: FontWeight.w800,
    letterSpacing: espacement,
    color: c.rougeRose,
  );

  TextStyle _corpsEcranSombre(
    double taille, {
    FontWeight poids = FontWeight.w600,
    Color couleur = _texte,
  }) => GoogleFonts.inter(fontSize: taille, fontWeight: poids, color: couleur);

  void _changerClasse(bool vip) {
    if (widget.vip == null) setState(() => _vipInterne = vip);
    widget.onClasseChangee?.call(vip);
  }

  Future<void> _choisirDate(int index) async {
    if (index == 2) {
      // Seule la date déjà choisie est cochée ; sinon aucune.
      final d = widget.date;
      final dejaChoisie = d == null ? null : DateTime(d.year, d.month, d.day);
      final initiale =
          dejaChoisie != null &&
              !dejaChoisie.isBefore(_premiere) &&
              !dejaChoisie.isAfter(_derniere)
          ? dejaChoisie
          : null;
      final choix = await showDatePicker(
        context: context,
        initialDate: initiale,
        firstDate: _premiere,
        lastDate: _derniere,
        helpText: 'Sélectionner la date de départ',
      );
      if (choix == null) return;
      widget.onDateChoisie?.call(choix);
      return;
    }
    final date = _premiere.add(Duration(days: index));
    widget.onDateChoisie?.call(date);
  }

  String _libelleJourEcranSombre(int decalage) {
    final jour = _premiere.add(Duration(days: decalage));
    final aujourdhui = DateTime.now();
    if (_memeJour(jour, aujourdhui.add(const Duration(days: 1)))) {
      return 'Demain';
    }
    if (_memeJour(jour, aujourdhui.add(const Duration(days: 2)))) {
      return 'Après-demain';
    }
    return DateFormat('EEE d', 'fr_FR').format(jour);
  }

  @override
  Widget build(BuildContext context) {
    // Heure, batterie… en blanc sur le fond sombre.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _fond,
        body: Stack(
          children: [
            // Lueur rouge en haut de l'écran.
            Positioned(
              top: -170,
              left: -60,
              child: IgnorePointer(
                child: Container(
                  width: 510,
                  height: 420,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _rouge.withValues(alpha: 0.55),
                        _rouge.withValues(alpha: 0.12),
                        _rouge.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.6, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            // Fine grille futuriste.
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 300,
              child: IgnorePointer(
                child: CustomPaint(painter: _GrillePainterEcranSombre()),
              ),
            ),
            // Contenu principal (scrollable).
            SafeArea(
              bottom: false,
              child: _FonduHaut(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    10,
                    20,
                    // + hauteur de la barre flottante.
                    (widget.afficherNavigation ? 110 : 24) +
                        MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _enteteEcranSombre(),
                      const SizedBox(height: 10),
                      _accrocheEcranSombre(),
                      const SizedBox(height: 10),
                      _selecteurClasseEcranSombre(),
                      const SizedBox(height: 16),
                      _carteReservationEcranSombre(),
                      const SizedBox(height: 8),
                      _offresEcranSombre(),
                    ],
                  ),
                ),
              ),
            ),
            if (widget.afficherNavigation)
              Positioned(
                left: 14,
                right: 14,
                bottom: 18,
                child: SafeArea(
                  top: false,
                  child: NavigationEcranSombre(
                    indexActif: 0,
                    accent: _accent,
                    vip: _vip,
                    onTap: (i) => widget.onNavigation?.call(i),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------- En-tête ----------
  Widget _enteteEcranSombre() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _boutonIconeEcranSombre(Icons.menu_rounded, 'Menu', widget.onMenu),
        // Logo ETV (texte).
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Text(
                'ETV',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 10,
                  color: _or,
                ),
              ),
            ),
          ],
        ),
        _boutonProfilEcranSombre(),
      ],
    );
  }

  // Avatar avec les initiales (comme sur les autres écrans) -> Profil.
  Widget _boutonProfilEcranSombre() {
    final initiales = widget.initiales;
    return Semantics(
      button: true,
      label: 'Profil',
      child: Material(
        color: Colors.white.withValues(alpha: 0.05),
        shape: CircleBorder(
          side: BorderSide(color: _or.withValues(alpha: 0.7), width: 1.2),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: widget.onProfil,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: initiales == null
                  ? Icon(Icons.person_outline, color: _texte, size: 21)
                  : Text(
                      initiales,
                      style: const TextStyle(
                        fontFamily: 'Lobster',
                        color: _or,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _boutonIconeEcranSombre(
    IconData icone,
    String libelle,
    VoidCallback? onTap,
  ) {
    return Semantics(
      button: true,
      label: libelle,
      child: Material(
        color: Colors.white.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icone, color: _texte, size: 21),
          ),
        ),
      ),
    );
  }

  Widget _accrocheEcranSombre() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'BONJOUR, ${(widget.nom ?? 'voyageur').toUpperCase()}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _monoEcranSombre(11, _or, espacement: 2),
        ),
        const SizedBox(height: 10),
        Text(
          'Où allez-vous aujourd\'hui ?',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          // Même style que l'accueil MVST.
          style: TextStyle(
            color: _texte,
            fontWeight: FontWeight.w900,
            fontSize: MediaQuery.of(context).size.width * 0.055,
            height: 1.15,
            letterSpacing: -0.8,
          ),
        ),
      ],
    );
  }

  // ---------- Standard / VIP ----------
  Widget _selecteurClasseEcranSombre() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _segmentEcranSombre(
              'Standard',
              Icons.directions_bus_outlined,
              !_vip,
              () => _changerClasse(false),
              vip: false,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _segmentEcranSombre(
              'VIP',
              Icons.workspace_premium_outlined,
              _vip,
              () => _changerClasse(true),
              vip: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmentEcranSombre(
    String libelle,
    IconData icone,
    bool actif,
    VoidCallback onTap, {
    required bool vip,
  }) {
    final fond = actif ? (vip ? _or : c.ecranDeChargement) : Colors.transparent;
    final texte = actif ? (vip ? _texteSurOr : Colors.white) : _texteDoux;
    final bord = actif
        ? (vip
              ? _or.withValues(alpha: 0.7)
              : _rougeClair.withValues(alpha: 0.55))
        : Colors.transparent;
    return Semantics(
      button: true,
      selected: actif,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 46,
        decoration: BoxDecoration(
          color: fond,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: bord),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icone, size: 18, color: texte),
                const SizedBox(width: 8),
                Text(libelle, style: _corpsEcranSombre(15, couleur: texte)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Carte de réservation (forme de billet) ----------
  Widget _carteReservationEcranSombre() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: _vip
              ? _or.withValues(alpha: 0.45)
              : c.rougeRose.withValues(alpha: 0.50),
          // : Colors.white.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            // Même ombre en VIP qu'en Standard (l'ancienne lueur dorée
            // éclaircissait le milieu de l'écran).
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 50,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _vip ? 'TICKET VIP · PREMIÈRE CLASSE' : 'TICKET STANDARD',
                style: _monoEcranSombre(10, _accent, espacement: 2),
              ),
              // Espace minimum entre le libellé et l'accroche.
              const SizedBox(width: 10),
              // Défile tout seul si la place manque (petits écrans).
              Flexible(
                child: _TexteDefilant(
                  _vip ? 'Le confort en plus' : 'Votre voyage, notre priorité',
                  style: _corpsEcranSombre(
                    12,
                    poids: FontWeight.w400,
                    couleur: _texteDoux,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _trajetEcranSombre(),
          const SizedBox(height: 16),
          _decoupeBilletEcranSombre(),
          const SizedBox(height: 16),
          _datesEcranSombre(),
          const SizedBox(height: 14),
          _champEcranSombre(
            icone: Icons.schedule_rounded,
            etiquette: 'HEURE',
            valeur: widget.heure ?? 'Choisir heure de départ',
            onTap: widget.onChoisirHeure,
          ),
          const SizedBox(height: 14),
          _boutonPrincipalEcranSombre(),
        ],
      ),
    );
  }

  Widget _trajetEcranSombre() {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _pointRonds, width: 2),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: CustomPaint(
                      size: const Size(2, double.infinity),
                      painter: _PointillesVerticauxPainterEcranSombre(
                        Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _pointRonds,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          // Deux champs de ville (départ et destination) avec bouton d'inversion.
          Expanded(
            child: Stack(
              children: [
                Column(
                  children: [
                    _champVilleEcranSombre(
                      "Ville de départ",
                      'DÉPART',
                      widget.depart,
                      widget.onChoisirDepart,
                    ),
                    const SizedBox(height: 8),
                    _champVilleEcranSombre(
                      "Ville de destination",
                      'DESTINATION',
                      widget.destination,
                      widget.onChoisirDestination,
                    ),
                  ],
                ),
                Positioned(
                  right: 12,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Semantics(
                      button: true,
                      label: 'Inverser départ et destination',
                      child: Material(
                        color: _surfaceBouton,
                        shape: CircleBorder(
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: widget.onInverser,
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.swap_vert_rounded,
                              color: _accent,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Champ de ville ----------
  Widget _champVilleEcranSombre(
    String labelle,
    String etiquette,
    String? valeur,
    VoidCallback? onTap,
  ) {
    return Material(
      color: Colors.white.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.fromLTRB(14, 10, 64, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(etiquette, style: _monoDepDestEcranSombre(10, _texteDoux)),
              const SizedBox(height: 2),
              Text(
                valeur ?? labelle,
                overflow: TextOverflow.ellipsis,
                // Invite discrète ; la ville choisie reste bien visible.
                style: valeur == null
                    ? _corpsEcranSombre(
                        12,
                        poids: FontWeight.w400,
                        couleur: _texteDoux,
                      )
                    : _corpsEcranSombre(16),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Découpe du billet ----------
  Widget _decoupeBilletEcranSombre() {
    return SizedBox(
      height: 18,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(double.infinity, 1),
            painter: _PointillesHorizontauxPainterEcranSombre(
              c.rougeRose.withValues(alpha: 0.45),
            ),
          ),
          Positioned(
            left: -27,
            child: Container(
              width: 18,
              height: 18,
              decoration: const BoxDecoration(
                color: _fond,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: -27,
            child: Container(
              width: 18,
              height: 18,
              decoration: const BoxDecoration(
                color: _fond,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Sélecteur de date ----------
  Widget _datesEcranSombre() {
    final autre = _dateIndex == 2
        ? DateFormat('dd/MM', 'fr_FR').format(widget.date!)
        : 'Autre date';
    final libelles = [
      _libelleJourEcranSombre(0),
      _libelleJourEcranSombre(1),
      autre,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.calendar_today_outlined, size: 14, color: c.rougeRose),
            const SizedBox(width: 6),
            Text(
              'DATE DE DÉPART',
              style: _monoDepDestEcranSombre(10, _texteDoux),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(3, (i) {
            final actif = _dateIndex == i;
            return Expanded(
              // « Après-demain » est plus long : il prend un peu plus de place.
              flex: const [9, 12, 10][i],
              child: Padding(
                padding: EdgeInsets.only(right: i < 2 ? 6 : 0),
                child: Semantics(
                  button: true,
                  selected: actif,
                  child: Material(
                    color: actif
                        ? (_vip
                              ? _or.withValues(alpha: 0.14)
                              : _rouge.withValues(alpha: 0.22))
                        : Colors.white.withValues(alpha: 0.03),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: actif
                            ? _accent
                            : Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _choisirDate(i),
                      child: SizedBox(
                        height: 44,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                libelles[i],
                                maxLines: 1,
                                style: _corpsEcranSombre(
                                  13,
                                  couleur: actif ? _texte : _texteDoux,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  // ---------- Champ de saisie ----------
  Widget _champEcranSombre({
    required IconData icone,
    required String etiquette,
    required String valeur,
    VoidCallback? onTap,
    bool fleche = false,
  }) {
    return Material(
      color: Colors.white.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Icon(icone, size: 19, color: _vip ? _accent : c.rougeRose),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      etiquette,
                      style: _monoDepDestEcranSombre(9, _texteDoux),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      valeur,
                      overflow: TextOverflow.ellipsis,
                      style: widget.heure == null
                          ? _corpsEcranSombre(
                              14,
                              poids: FontWeight.w400,
                              couleur: _texteDoux,
                            )
                          : _corpsEcranSombre(16),
                    ),
                  ],
                ),
              ),
              if (fleche)
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: _texteDoux,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _boutonPrincipalEcranSombre() {
    final couleurTexte = _vip ? _texteSurOr : Colors.white;
    return SizedBox(
      height: 56,
      child: ElevatedButton.icon(
        onPressed: widget.chargement
            ? null
            : () => widget.onChoisirPlace?.call(_vip),
        icon: widget.chargement
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: couleurTexte,
                ),
              )
            : const Icon(Icons.event_seat_outlined, size: 21),
        label: Text(
          _vip ? 'Choisir ma place VIP' : 'Choisir ma place',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _vip ? _or : c.ecranDeChargement,
          foregroundColor: couleurTexte,
          disabledBackgroundColor: (_vip ? _or : _rouge).withValues(alpha: 0.6),
          disabledForegroundColor: couleurTexte,
          elevation: 0,
          // Même bordure que le bouton « Standard » / « VIP » actif.
          side: BorderSide(
            color: _vip
                ? _or.withValues(alpha: 0.7)
                : _rougeClair.withValues(alpha: 0.55),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  // ---------- Actualités & offres ----------
  Widget _offresEcranSombre() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'ACTUALITÉS & OFFRES',
              style: _monoEcranSombre(11, _texteDoux, espacement: 2),
            ),
            TextButton(
              onPressed: widget.onVoirOffres,
              style: TextButton.styleFrom(
                foregroundColor: _or,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                'Tout voir',
                style: _corpsEcranSombre(13, couleur: _or),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _or.withValues(alpha: 0.30)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _rouge.withValues(alpha: 0.28),
                _or.withValues(alpha: 0.10),
              ],
            ),
          ),
          child: Row(
            children: [
              // À remplacer par l'image de l'offre (ex. Image.network / Image.asset).
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.30),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '[Visuel]',
                  style: _corpsEcranSombre(
                    9,
                    poids: FontWeight.w400,
                    couleur: _texteDoux,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '[Titre de l\'offre du moment]',
                      style: _corpsEcranSombre(15),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '[Courte description de l\'offre]',
                      style: _corpsEcranSombre(
                        12,
                        poids: FontWeight.w400,
                        couleur: _texteDoux,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------- Barre de navigation flottante (aussi utilisée par Home) ----------
class NavigationEcranSombre extends StatelessWidget {
  const NavigationEcranSombre({
    super.key,
    required this.indexActif,
    required this.onTap,
    this.accent = CouleursEcranSombre.rougeClair,
    this.vip = false,
  });

  final int indexActif;
  final ValueChanged<int> onTap;
  final Color accent;

  /// Vrai quand l'onglet VIP est sélectionné sur l'accueil.
  final bool vip;

  static const _onglets = [
    (Icons.home_rounded, 'Accueil'),
    (Icons.confirmation_number_outlined, 'Tickets'),
    (Icons.list_alt_rounded, 'Historique'),
    (Icons.info_outline_rounded, 'Infos'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xEB1A161D),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: vip
              ? CouleursEcranSombre.or.withValues(alpha: 0.5)
              : c.rougeRose.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: List.generate(_onglets.length, (i) {
          final actif = i == indexActif;
          // Icônes et libellés en rouge bordeau (onglet inactif atténué).
          final couleur = actif
              ? (vip ? CouleursEcranSombre.or : c.couleurBottomVavBar)
              : const Color.fromARGB(255, 142, 142, 142);
          return Expanded(
            child: Semantics(
              button: true,
              selected: actif,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => onTap(i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_onglets[i].$1, size: 22, color: couleur),
                    const SizedBox(height: 4),
                    Text(
                      _onglets[i].$2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: actif ? FontWeight.w600 : FontWeight.w500,
                        color: couleur,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ---------- Dessins ----------
class _GrillePainterEcranSombre extends CustomPainter {
  const _GrillePainterEcranSombre();

  @override
  void paint(Canvas canvas, Size size) {
    final trait = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 1;
    const pas = 26.0;
    for (double x = 0; x <= size.width; x += pas) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), trait);
    }
    for (double y = 0; y <= size.height; y += pas) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), trait);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PointillesVerticauxPainterEcranSombre extends CustomPainter {
  _PointillesVerticauxPainterEcranSombre(this.couleur);
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final trait = Paint()
      ..color = couleur
      ..strokeWidth = 2;
    double y = 0;
    while (y < size.height) {
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, math.min(y + 4, size.height)),
        trait,
      );
      y += 8;
    }
  }

  @override
  bool shouldRepaint(
    covariant _PointillesVerticauxPainterEcranSombre oldDelegate,
  ) => oldDelegate.couleur != couleur;
}

class _PointillesHorizontauxPainterEcranSombre extends CustomPainter {
  _PointillesHorizontauxPainterEcranSombre(this.couleur);
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final trait = Paint()
      ..color = couleur
      ..strokeWidth = 1;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(math.min(x + 5, size.width), 0),
        trait,
      );
      x += 9;
    }
  }

  @override
  bool shouldRepaint(
    covariant _PointillesHorizontauxPainterEcranSombre oldDelegate,
  ) => oldDelegate.couleur != couleur;
}

// ════════════════════════════════════════════════════════════════════════════
// ÉCRAN CLAIR (fond blanc)
// ════════════════════════════════════════════════════════════════════════════

class CouleursEcranClair {
  static const Color fond = Color(0xFFFFFFFF);
  static const Color rouge = Color(0xFFC8102E);
  static const Color rougeClair = Color(
    0xFFC8102E,
  ); // accent : rouge plein, lisible sur blanc
  static const Color or = Color(0xFFB06F0A); // or foncé pour les textes
  static const Color orFond = Color(0xFFF2A93B); // or vif pour les aplats (VIP)
  static const Color texte = Color(0xFF17141A);
  static const Color texteDoux = Color(0xFF6E6873);
  static const Color surfaceBouton = Color(0xFFFFFFFF);
  static const Color texteSurOr = Color(0xFF1A1206);
}

class EcranClair extends StatefulWidget {
  const EcranClair({
    super.key,
    this.vipParDefaut = false,
    this.vip,
    this.depart,
    this.destination,
    this.heure,
    this.date,
    this.premiereDate,
    this.derniereDate,
    this.chargement = false,
    this.afficherNavigation = true,
    this.onMenu,
    this.onNotifications,
    this.initiales,
    this.onProfil,
    this.nom,
    this.onChoisirDepart,
    this.onChoisirDestination,
    this.onInverser,
    this.onDateChoisie,
    this.onChoisirHeure,
    this.onClasseChangee,
    this.onChoisirPlace,
    this.onVoirOffres,
    this.onNavigation,
  });

  /// Classe affichée à l'ouverture (si [vip] n'est pas fourni).
  final bool vipParDefaut;

  /// Classe pilotée par le parent (null = gérée en interne).
  final bool? vip;

  /// Valeurs déjà choisies (null = texte d'invite).
  final String? depart;
  final String? destination;
  final String? heure;
  final DateTime? date;

  /// Première et dernière date réservables (par défaut : aujourd'hui → +1 an).
  final DateTime? premiereDate;
  final DateTime? derniereDate;

  /// Affiche un indicateur dans le bouton principal.
  final bool chargement;

  /// false quand la barre de navigation est fournie par la coque (Home).
  final bool afficherNavigation;

  final VoidCallback? onMenu;
  final VoidCallback? onNotifications;

  /// Initiales de l'utilisateur connecté (null = icône personne).
  final String? initiales;
  final VoidCallback? onProfil;

  /// Prénom affiché dans « BONJOUR, … » (null = « VOYAGEUR »).
  final String? nom;
  final VoidCallback? onChoisirDepart;
  final VoidCallback? onChoisirDestination;
  final VoidCallback? onInverser;
  final ValueChanged<DateTime>? onDateChoisie;
  final VoidCallback? onChoisirHeure;

  /// true = VIP, false = Standard.
  final ValueChanged<bool>? onClasseChangee;

  /// Reçoit true pour une place VIP, false pour une place standard.
  final ValueChanged<bool>? onChoisirPlace;
  final VoidCallback? onVoirOffres;

  /// 0 Accueil, 1 Tickets, 2 Historique, 3 Infos.
  final ValueChanged<int>? onNavigation;

  @override
  State<EcranClair> createState() => _EcranClairState();
}

class _EcranClairState extends State<EcranClair> {
  static const Color _fond = CouleursEcranClair.fond;
  static const Color _rouge = CouleursEcranClair.rouge;
  static const Color _rougeClair = CouleursEcranClair.rougeClair;
  static const Color _or = CouleursEcranClair.or;
  static const Color _texte = CouleursEcranClair.texte;
  static const Color _texteDoux = CouleursEcranClair.texteDoux;
  static const Color _surfaceBouton = CouleursEcranClair.surfaceBouton;
  static const Color _texteSurOr = CouleursEcranClair.texteSurOr;
  static const Color _orFond = CouleursEcranClair.orFond;

  late bool _vipInterne;

  @override
  void initState() {
    super.initState();
    _vipInterne = widget.vipParDefaut;
  }

  bool get _vip => widget.vip ?? _vipInterne;

  Color get _accent => _vip ? _or : _rougeClair;

  DateTime get _premiere {
    // Jamais avant demain : pas de réservation pour le jour même.
    final n = DateTime.now();
    final demain = DateTime(n.year, n.month, n.day + 1);
    final p = widget.premiereDate;
    if (p == null) return demain;
    final premiere = DateTime(p.year, p.month, p.day);
    return premiere.isBefore(demain) ? demain : premiere;
  }

  DateTime get _derniere {
    final d =
        widget.derniereDate ?? DateTime.now().add(const Duration(days: 365));
    return DateTime(d.year, d.month, d.day);
  }

  static bool _memeJour(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Index de la pastille de date active (-1 = aucune).
  int get _dateIndex {
    final d = widget.date;
    if (d == null) return -1;
    if (_memeJour(d, _premiere)) return 0;
    if (_memeJour(d, _premiere.add(const Duration(days: 1)))) return 1;
    return 2;
  }

  TextStyle _monoDepDestEcranClaire(
    double taille,
    Color couleur, {
    double espacement = 1.5,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: taille,
    fontWeight: FontWeight.w800,
    letterSpacing: espacement,
    color: c.rougeRose2,
  );

  TextStyle _monoEcranClaire(
    double taille,
    Color couleur, {
    double espacement = 1.5,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: taille,
    fontWeight: FontWeight.w500,
    letterSpacing: espacement,
    color: couleur,
  );

  TextStyle _corpsEcranClaire(
    double taille, {
    FontWeight poids = FontWeight.w600,
    Color couleur = _texte,
  }) => GoogleFonts.inter(fontSize: taille, fontWeight: poids, color: couleur);

  void _changerClasse(bool vip) {
    if (widget.vip == null) setState(() => _vipInterne = vip);
    widget.onClasseChangee?.call(vip);
  }

  Future<void> _choisirDate(int index) async {
    if (index == 2) {
      // Seule la date déjà choisie est cochée ; sinon aucune.
      final d = widget.date;
      final dejaChoisie = d == null ? null : DateTime(d.year, d.month, d.day);
      final initiale =
          dejaChoisie != null &&
              !dejaChoisie.isBefore(_premiere) &&
              !dejaChoisie.isAfter(_derniere)
          ? dejaChoisie
          : null;
      final choix = await showDatePicker(
        context: context,
        initialDate: initiale,
        firstDate: _premiere,
        lastDate: _derniere,
        helpText: 'Sélectionner la date de départ',
      );
      if (choix == null) return;
      widget.onDateChoisie?.call(choix);
      return;
    }
    final date = _premiere.add(Duration(days: index));
    widget.onDateChoisie?.call(date);
  }

  String _libelleJourEcranClaire(int decalage) {
    final jour = _premiere.add(Duration(days: decalage));
    final aujourdhui = DateTime.now();
    if (_memeJour(jour, aujourdhui.add(const Duration(days: 1)))) {
      return 'Demain';
    }
    if (_memeJour(jour, aujourdhui.add(const Duration(days: 2)))) {
      return 'Après-demain';
    }
    return DateFormat('EEE d', 'fr_FR').format(jour);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: c.rosePale,
        body: Stack(
          children: [
            // Lueur rouge en haut de l'écran.
            // Positioned(
            //   top: -170,
            //   left: -60,
            //   child: IgnorePointer(
            //     child: Container(
            //       width: 510,
            //       height: 420,
            //       decoration: BoxDecoration(
            //         shape: BoxShape.circle,
            //         gradient: RadialGradient(
            //           colors: [
            //             _rouge.withValues(alpha: 0.16),
            //             _rouge.withValues(alpha: 0.05),
            //             _rouge.withValues(alpha: 0.0),
            //           ],
            //           stops: const [0.0, 0.6, 1.0],
            //         ),
            //       ),
            //     ),
            //   ),
            // ),

            // Fine grille futuriste.
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 300,
              child: IgnorePointer(
                child: CustomPaint(painter: _GrillePainterEcranClair()),
              ),
            ),
            SafeArea(
              bottom: false,
              child: _FonduHaut(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    10,
                    20,
                    // + hauteur de la barre flottante, pour que le bas de
                    // l'écran ne reste pas caché dessous.
                    (widget.afficherNavigation ? 110 : 24) +
                        MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _enteteEcranClaire(),
                      const SizedBox(height: 10),
                      _accrocheEcranClaire(),
                      const SizedBox(height: 10),
                      _selecteurClasseEcranClaire(),
                      const SizedBox(height: 16),
                      _carteReservationEcranClaire(),
                      const SizedBox(height: 8),
                      _offresEcranClaire(),
                    ],
                  ),
                ),
              ),
            ),
            if (widget.afficherNavigation)
              Positioned(
                left: 14,
                right: 14,
                bottom: 18,
                child: SafeArea(
                  top: false,
                  child: NavigationEcranClair(
                    indexActif: 0,
                    accent: _accent,
                    vip: _vip,
                    onTap: (i) => widget.onNavigation?.call(i),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------- En-tête ----------
  Widget _enteteEcranClaire() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _boutonIconeEcranClaire(Icons.menu_rounded, 'Menu', widget.onMenu),
        // Logo ETV .
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Text(
                'ETV',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 10,
                  color: c.rougeBordeau2B,
                ),
              ),
            ),
          ],
        ),
        _boutonProfilEcranClaire(),
      ],
    );
  }

  // Avatar avec les initiales (comme sur les autres écrans) -> Profil.
  Widget _boutonProfilEcranClaire() {
    final initiales = widget.initiales;
    return Semantics(
      button: true,
      label: 'Profil',
      child: Material(
        color: Colors.black.withValues(alpha: 0.04),
        shape: CircleBorder(
          side: BorderSide(
            color: c.rougeBordeau2B.withValues(alpha: 0.7),
            width: 1.2,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: widget.onProfil,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: initiales == null
                  ? Icon(Icons.person_outline, color: _texte, size: 21)
                  : Text(
                      initiales,
                      style: TextStyle(
                        fontFamily: 'Lobster',
                        color: c.rougeBordeau2B,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _boutonIconeEcranClaire(
    IconData icone,
    String libelle,
    VoidCallback? onTap,
  ) {
    return Semantics(
      button: true,
      label: libelle,
      child: Material(
        color: Colors.black.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: c.rougeBordeau2B.withValues(alpha: 0.12)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icone, color: c.rougeBordeau2B, size: 21),
          ),
        ),
      ),
    );
  }

  Widget _accrocheEcranClaire() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'BONJOUR, ${(widget.nom ?? 'voyageur').toUpperCase()}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _monoEcranClaire(11, _or, espacement: 2),
        ),
        const SizedBox(height: 10),
        Text(
          'Où allez-vous aujourd\'hui ?',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          // Même style que l'accueil MVST.
          style: TextStyle(
            color: _texte,
            fontWeight: FontWeight.w900,
            fontSize: MediaQuery.of(context).size.width * 0.055,
            height: 1.15,
            letterSpacing: -0.8,
          ),
        ),
      ],
    );
  }

  // ---------- Standard / VIP ----------
  Widget _selecteurClasseEcranClaire() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        //color: Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _vip ? _orFond.withValues(alpha: 0.8) : c.rougeBordeau2B,
        ),
        // border: Border.all(color: Colors.black.withValues(alpha: 0.10)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _segmentEcranClaire(
              'Standard',
              Icons.directions_bus_outlined,
              !_vip,
              () => _changerClasse(false),
              vip: false,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _segmentEcranClaire(
              'VIP',
              Icons.workspace_premium_outlined,
              _vip,
              () => _changerClasse(true),
              vip: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmentEcranClaire(
    String libelle,
    IconData icone,
    bool actif,
    VoidCallback onTap, {
    required bool vip,
  }) {
    final fond = actif
        ? (vip ? _orFond : c.rougeBordeau2B)
        : Colors.transparent;
    final texte = actif ? (vip ? _texteSurOr : Colors.white) : _texteDoux;
    final bord = actif
        ? (vip ? _orFond : _rougeClair.withValues(alpha: 0.55))
        : Colors.transparent;
    return Semantics(
      button: true,
      selected: actif,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 46,
        decoration: BoxDecoration(
          color: fond,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: bord),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icone, size: 18, color: texte),
                const SizedBox(width: 8),
                Text(libelle, style: _corpsEcranClaire(15, couleur: texte)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Carte de réservation (forme de billet EcranClaire) ----------
  Widget _carteReservationEcranClaire() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        // color: c.rosePale,
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: _vip ? _orFond.withValues(alpha: 0.8) : c.rougeBordeau2B,
        ),
        boxShadow: [
          BoxShadow(
            // Même ombre en VIP qu'en Standard (pas de halo doré).
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _vip ? 'TICKET VIP · PREMIÈRE CLASSE' : 'TICKET STANDARD',
                style: _monoEcranClaire(10, _accent, espacement: 2),
              ),
              // Espace minimum entre le libellé et l'accroche.
              const SizedBox(width: 10),
              // Défile tout seul si la place manque (petits écrans).
              Flexible(
                child: _TexteDefilant(
                  _vip ? 'Le confort en plus' : 'Votre voyage, notre priorité',
                  style: _corpsEcranClaire(
                    12,
                    poids: FontWeight.w400,
                    couleur: _texteDoux,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _trajetEcranClaire(),
          const SizedBox(height: 16),
          _decoupeBilletEcranClaire(),
          const SizedBox(height: 16),
          _datesEcranClaire(),
          const SizedBox(height: 14),
          _champEcranClaire(
            icone: Icons.schedule_rounded,
            etiquette: 'HEURE',
            valeur: widget.heure ?? 'Choisir heure de départ',
            onTap: widget.onChoisirHeure,
          ),
          const SizedBox(height: 14),
          _boutonPrincipalEcranClaire(),
        ],
      ),
    );
  }

  Widget _trajetEcranClaire() {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _accent, width: 2),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: CustomPaint(
                      size: const Size(2, double.infinity),
                      painter: _PointillesVerticauxPainterEcranClair(
                        Colors.black.withValues(alpha: 0.22),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Stack(
              children: [
                Column(
                  children: [
                    _champVilleEcranClaire(
                      "Ville de départ",
                      'DÉPART',
                      widget.depart,
                      widget.onChoisirDepart,
                    ),
                    const SizedBox(height: 8),
                    _champVilleEcranClaire(
                      "Ville de destination",
                      'DESTINATION',
                      widget.destination,
                      widget.onChoisirDestination,
                    ),
                  ],
                ),
                Positioned(
                  right: 12,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Semantics(
                      button: true,
                      label: 'Inverser départ et destination',
                      child: Material(
                        color: _surfaceBouton,
                        shape: CircleBorder(
                          side: BorderSide(
                            color: Colors.black.withValues(alpha: 0.16),
                          ),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: widget.onInverser,
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.swap_vert_rounded,
                              color: _accent,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _champVilleEcranClaire(
    String labelle,
    String etiquette,
    String? valeur,
    VoidCallback? onTap,
  ) {
    return Material(
      color: Colors.black.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.black.withValues(alpha: 0.10)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.fromLTRB(14, 10, 64, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(etiquette, style: _monoDepDestEcranClaire(10, _texteDoux)),
              const SizedBox(height: 2),
              Text(
                valeur ?? labelle,
                overflow: TextOverflow.ellipsis,
                // Invite discrète ; la ville choisie reste bien visible.
                style: valeur == null
                    ? _corpsEcranClaire(
                        12,
                        poids: FontWeight.w400,
                        couleur: _texteDoux,
                      )
                    : _corpsEcranClaire(16),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _decoupeBilletEcranClaire() {
    return SizedBox(
      height: 18,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(double.infinity, 1),
            painter: _PointillesHorizontauxPainterEcranClair(
              Colors.black.withValues(alpha: 0.20),
            ),
          ),
          // Découpes rondes sur les bords du billet.
          Positioned(
            left: -27,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: c.rosePale,
                shape: BoxShape.circle,
              ),
            ),
          ),
          // Découpes rondes sur les bords du billet.
          Positioned(
            right: -27,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: c.rosePale,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _datesEcranClaire() {
    final autre = _dateIndex == 2
        ? DateFormat('dd/MM', 'fr_FR').format(widget.date!)
        : 'Autre date';
    final libelles = [
      _libelleJourEcranClaire(0),
      _libelleJourEcranClaire(1),
      autre,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.calendar_today_outlined,
              size: 14,
              color: _texteDoux,
            ),
            const SizedBox(width: 6),
            Text(
              'DATE DE DÉPART',
              style: _monoDepDestEcranClaire(10, _texteDoux),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(3, (i) {
            final actif = _dateIndex == i;
            return Expanded(
              // « Après-demain » est plus long : il prend un peu plus de place.
              flex: const [9, 12, 10][i],
              child: Padding(
                padding: EdgeInsets.only(right: i < 2 ? 6 : 0),
                child: Semantics(
                  button: true,
                  selected: actif,
                  child: Material(
                    color: actif
                        ? (_vip
                              ? _orFond.withValues(alpha: 0.18)
                              : _rouge.withValues(alpha: 0.08))
                        : Colors.black.withValues(alpha: 0.03),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: actif
                            ? _accent
                            : Colors.black.withValues(alpha: 0.10),
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _choisirDate(i),
                      child: SizedBox(
                        height: 44,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                libelles[i],
                                maxLines: 1,
                                style: _corpsEcranClaire(
                                  13,
                                  couleur: actif ? _texte : _texteDoux,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _champEcranClaire({
    required IconData icone,
    required String etiquette,
    required String valeur,
    VoidCallback? onTap,
    bool fleche = false,
  }) {
    return Material(
      color: Colors.black.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.black.withValues(alpha: 0.10)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Icon(icone, size: 19, color: _vip ? _accent : c.rougeRose),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      etiquette,
                      style: _monoDepDestEcranClaire(9, _texteDoux),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      valeur,
                      overflow: TextOverflow.ellipsis,
                      style: widget.heure == null
                          ? _corpsEcranClaire(
                              14,
                              poids: FontWeight.w400,
                              couleur: _texteDoux,
                            )
                          : _corpsEcranClaire(16),
                    ),
                  ],
                ),
              ),
              if (fleche)
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: _texteDoux,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _boutonPrincipalEcranClaire() {
    final couleurTexte = _vip ? _texteSurOr : Colors.white;
    return SizedBox(
      height: 56,
      child: ElevatedButton.icon(
        onPressed: widget.chargement
            ? null
            : () => widget.onChoisirPlace?.call(_vip),
        icon: widget.chargement
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: couleurTexte,
                ),
              )
            : const Icon(Icons.event_seat_outlined, size: 21),
        label: Text(
          _vip ? 'Choisir ma place VIP' : 'Choisir ma place',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _vip ? _orFond : c.rougeBordeau2B,
          foregroundColor: couleurTexte,
          disabledBackgroundColor: (_vip ? _orFond : _rouge).withValues(
            alpha: 0.6,
          ),
          disabledForegroundColor: couleurTexte,
          elevation: 0,
          // Même bordure que le bouton « Standard » / « VIP » actif.
          side: BorderSide(
            color: _vip ? _orFond : _rougeClair.withValues(alpha: 0.55),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  // ---------- Actualités & offres ----------
  Widget _offresEcranClaire() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'ACTUALITÉS & OFFRES',
              style: _monoEcranClaire(11, _texteDoux, espacement: 2),
            ),
            TextButton(
              onPressed: widget.onVoirOffres,
              style: TextButton.styleFrom(
                foregroundColor: _or,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                'Tout voir',
                style: _corpsEcranClaire(13, couleur: _or),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _orFond.withValues(alpha: 0.45)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _rouge.withValues(alpha: 0.08),
                _orFond.withValues(alpha: 0.14),
              ],
            ),
          ),
          child: Row(
            children: [
              // À remplacer par l'image de l'offre (ex. Image.network / Image.asset).
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.30),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '[Visuel]',
                  style: _corpsEcranClaire(
                    9,
                    poids: FontWeight.w400,
                    couleur: _texteDoux,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '[Titre de l\'offre du moment]',
                      style: _corpsEcranClaire(15),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '[Courte description de l\'offre]',
                      style: _corpsEcranClaire(
                        12,
                        poids: FontWeight.w400,
                        couleur: _texteDoux,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------- Barre de navigation flottante (aussi utilisée par Home) ----------
class NavigationEcranClair extends StatelessWidget {
  const NavigationEcranClair({
    super.key,
    required this.indexActif,
    required this.onTap,
    this.accent = CouleursEcranClair.rougeClair,
    this.vip = false,
  });

  final int indexActif;
  final ValueChanged<int> onTap;
  final Color accent;

  /// Vrai quand l'onglet VIP est sélectionné sur l'accueil.
  final bool vip;

  static const _onglets = [
    (Icons.home_rounded, 'Accueil'),
    (Icons.confirmation_number_outlined, 'Tickets'),
    (Icons.list_alt_rounded, 'Historique'),
    (Icons.info_outline_rounded, 'Infos'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        // Bordure : or en VIP, rouge en Standard (comme l'onglet actif).
        border: Border.all(
          color: vip ? CouleursEcranClair.orFond : c.rougeBordeau2B,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: List.generate(_onglets.length, (i) {
          final actif = i == indexActif;
          // Icônes et libellés en rouge bordeau (onglet inactif atténué).
          final couleur = actif
              ? (vip ? CouleursEcranClair.orFond : c.rougeBordeau2B)
              : c.rougeBordeau.withValues(alpha: 0.55);
          return Expanded(
            child: Semantics(
              button: true,
              selected: actif,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => onTap(i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_onglets[i].$1, size: 22, color: couleur),
                    const SizedBox(height: 4),
                    Text(
                      _onglets[i].$2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: actif ? FontWeight.w600 : FontWeight.w500,
                        color: couleur,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ---------- Dessins ----------
class _GrillePainterEcranClair extends CustomPainter {
  const _GrillePainterEcranClair();

  @override
  void paint(Canvas canvas, Size size) {
    final trait = Paint()
      ..color = Colors.black.withValues(alpha: 0.04)
      ..strokeWidth = 1;
    const pas = 26.0;
    for (double x = 0; x <= size.width; x += pas) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), trait);
    }
    for (double y = 0; y <= size.height; y += pas) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), trait);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PointillesVerticauxPainterEcranClair extends CustomPainter {
  _PointillesVerticauxPainterEcranClair(this.couleur);
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final trait = Paint()
      ..color = couleur
      ..strokeWidth = 2;
    double y = 0;
    while (y < size.height) {
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, math.min(y + 4, size.height)),
        trait,
      );
      y += 8;
    }
  }

  @override
  bool shouldRepaint(
    covariant _PointillesVerticauxPainterEcranClair oldDelegate,
  ) => oldDelegate.couleur != couleur;
}

class _PointillesHorizontauxPainterEcranClair extends CustomPainter {
  _PointillesHorizontauxPainterEcranClair(this.couleur);
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final trait = Paint()
      ..color = couleur
      ..strokeWidth = 1;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(math.min(x + 5, size.width), 0),
        trait,
      );
      x += 9;
    }
  }

  @override
  bool shouldRepaint(
    covariant _PointillesHorizontauxPainterEcranClair oldDelegate,
  ) => oldDelegate.couleur != couleur;
}

/// Fait disparaître en douceur le contenu qui défile sous la barre d'état
/// (au lieu d'être coupé net sous l'heure et la batterie).
/// Le fondu fait 10 px : la marge du haut, donc rien n'est estompé au repos.
class _FonduHaut extends StatelessWidget {
  const _FonduHaut({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [Colors.transparent, Colors.black],
        stops: [
          0.0,
          rect.height == 0 ? 0.0 : (10 / rect.height).clamp(0.0, 1.0),
        ],
      ).createShader(rect),
      child: child,
    );
  }
}

/// Texte sur une ligne qui défile horizontalement, en boucle, quand il est
/// trop long pour la place disponible. S'il tient, il reste immobile
/// (aligné à droite).
class _TexteDefilant extends StatefulWidget {
  const _TexteDefilant(this.texte, {required this.style});

  final String texte;
  final TextStyle style;

  @override
  State<_TexteDefilant> createState() => _TexteDefilantState();
}

class _TexteDefilantState extends State<_TexteDefilant>
    with SingleTickerProviderStateMixin {
  /// Vitesse de défilement, en pixels par seconde.
  static const double _vitesse = 30;

  /// Espace entre la fin du texte et sa répétition.
  static const double _ecart = 40;

  late final AnimationController _controleur = AnimationController(
    vsync: this,
  );
  double _distance = 0;

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  void _demarrer(double distance) {
    if (distance == _distance) return;
    _distance = distance;
    _controleur
      ..stop()
      ..duration = Duration(
        milliseconds: (distance / _vitesse * 1000).round(),
      )
      ..repeat();
  }

  void _arreter() {
    if (_distance == 0) return;
    _distance = 0;
    _controleur
      ..stop()
      ..value = 0;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final peintre = TextPainter(
          text: TextSpan(text: widget.texte, style: widget.style),
          maxLines: 1,
          textDirection: Directionality.of(context),
        )..layout();
        final largeurTexte = peintre.width;
        final hauteur = peintre.height;
        peintre.dispose();

        // Le texte tient : affichage normal, sans animation.
        if (largeurTexte <= contraintes.maxWidth) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _arreter();
          });
          return Text(
            widget.texte,
            maxLines: 1,
            textAlign: TextAlign.right,
            style: widget.style,
          );
        }

        // Le texte déborde : il défile en boucle.
        final pas = largeurTexte + _ecart;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _demarrer(pas);
        });
        return SizedBox(
          height: hauteur,
          child: ClipRect(
            child: AnimatedBuilder(
              animation: _controleur,
              builder: (context, _) => OverflowBox(
                alignment: Alignment.centerLeft,
                minWidth: 0,
                maxWidth: double.infinity,
                child: Transform.translate(
                  offset: Offset(-_controleur.value * pas, 0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(widget.texte, maxLines: 1, style: widget.style),
                      const SizedBox(width: _ecart),
                      Text(widget.texte, maxLines: 1, style: widget.style),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
