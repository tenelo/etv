import 'dart:convert';

import 'package:etv/authentification/connection.dart';
import 'package:etv/config/config.dart';
import 'package:etv/config/responsive.dart';
import 'package:etv/mes_services/auth_service.dart';
import 'package:etv/mes_services/mesFonctions.dart';
import 'package:etv/models/models.dart';
import 'package:etv/screens/commande.dart';
import 'package:etv/services/api_client.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Page d'accueil ETV.
// Interface propre a ETV (bandeau « E T V », cartes depart/destination, date,
// heure). La logique est celle de l'accueil MVST : lignes via api_lignes.php,
// controle du compte via verifierUtilisateur.php, tarifs via
// getPrixDesTickets.php, puis ouverture de l'ecran Commande.

class Accueil extends StatefulWidget {
  const Accueil({super.key});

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
  final _formKey = GlobalKey<FormState>();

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
    if (!_formKey.currentState!.validate()) return;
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

  Future<DateTime?> _selectionDate(BuildContext context) async {
    try {
      return await showDatePicker(
        helpText: 'Sélectionner la date de départ',
        context: context,
        firstDate: _premiereDate,
        lastDate: _derniereDate,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;

    return ResponsiveBuilder(
      builder: (context, r) {
        final topBannerHeight = r.h(0.23);
        final cardHeight = r.h(0.11).clamp(56.0, 84.0);
        final logoFontSize = r.sp(38, min: 26, max: 44);
        final logoLetterSpacing = r.r(4, min: 2.5, max: 5.5);
        final logoWordSpacing = r.r(12, min: 8, max: 16);
        final sheetOverlap = r.r(24, min: 16, max: 32);
        final sheetRadius = r.r(32, min: 24, max: 40);

        return SafeArea(
          child: Stack(
            children: [
              // Bandeau rouge ETV
              Container(
                color: c.couleurPrimaireA,
                width: r.width,
                height: topBannerHeight,
                child: Padding(
                  padding: EdgeInsets.only(top: r.h(0.01)),
                  child: Center(
                    child: Text(
                      "E T V",
                      style: TextStyle(
                        wordSpacing: logoWordSpacing,
                        letterSpacing: logoLetterSpacing,
                        fontSize: logoFontSize,
                        fontFamily: 'Playfair Display',
                        color: c.couleurSecondaireA,
                      ),
                    ),
                  ),
                ),
              ),

              // CARTE FORMULAIRE
              Positioned(
                top: topBannerHeight - sheetOverlap,
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(sheetRadius),
                      topRight: Radius.circular(sheetRadius),
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: r.w(0.01),
                      top: r.h(0.01) + sheetOverlap,
                      right: r.w(0.01),
                      bottom: r.h(0.005),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 5.0, right: 5.0),
                      child: Container(
                        color: c.homeBackground,
                        child: Form(
                          key: _formKey,
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(height: r.h(0.02)),
                                _buildTypeVoyage(c, r),
                                _buildTrajetCard(c, cardHeight, r),
                                _buildDateCard(c, cardHeight, r),
                                _buildHeureCard(c, cardHeight, r),
                                _buildBoutons(c, r),
                                _buildResume(c, r),
                                SizedBox(height: r.h(0.015)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Choix Standard / VIP (ajout par rapport a l'accueil ETV d'origine)
  Widget _buildTypeVoyage(dynamic c, Responsive r) {
    Widget choix(String type, String libelle, IconData icone) {
      final bool actif = _typeVoyage == type;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(r.r(6)),
          onTap: () => _changerType(type),
          child: Container(
            padding: EdgeInsets.symmetric(vertical: r.h(0.012)),
            decoration: BoxDecoration(
              color: actif ? c.couleurPrimaireA : Colors.transparent,
              borderRadius: BorderRadius.circular(r.r(6)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icone,
                  size: r.sp(18, min: 15, max: 21),
                  color: actif ? Colors.white : c.couleurSecondaireA,
                ),
                const SizedBox(width: 6),
                Text(
                  libelle,
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontWeight: FontWeight.bold,
                    fontSize: r.sp(13, min: 11, max: 15),
                    color: actif ? Colors.white : c.couleurSecondaireA,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(0.8, 1.0, 0.8, 2),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r.r(6)),
          side: BorderSide(color: c.couleurSecondaireA),
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Row(
            children: [
              choix('standard', 'Standard', Icons.airport_shuttle_sharp),
              const SizedBox(width: 3),
              choix('vip', 'VIP', Icons.airline_seat_recline_extra),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrajetCard(dynamic c, double cardHeight, Responsive r) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0.8, 1.0, 0.8, 2),
      child: SizedBox(
        width: double.infinity,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: cardHeight),
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r.r(6)),
              side: BorderSide(color: c.couleurSecondaireA),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Départ
                Expanded(
                  child: FormField<String>(
                    validator: (_) =>
                        departSelectionne == null ? 'Départ invalide' : null,
                    builder: (state) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButton<String>(
                          isExpanded: true,
                          hint: Text(
                            ' Sélectionner Départ',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: r.sp(14),
                              color: c.couleurSecondaireA,
                            ),
                          ),
                          iconSize: r.sp(26, min: 20, max: 30),
                          value: departSelectionne,
                          iconEnabledColor: c.couleurSecondaireA,
                          onChanged: (val) {
                            setState(() {
                              departSelectionne = val;
                              destinationSelectionnee = null;
                            });
                            state.didChange(val);
                          },
                          items: listeDeparts
                              .map(
                                (v) => DropdownMenuItem(
                                  value: v,
                                  child: Text(
                                    v,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                        if (state.hasError)
                          Text(
                            state.errorText ?? '',
                            style: const TextStyle(color: Colors.red),
                          ),
                      ],
                    ),
                  ),
                ),
                Icon(
                  Icons.airport_shuttle_sharp,
                  color: c.couleurSecondaireA,
                  size: r.sp(19, min: 16, max: 22),
                ),
                // Destination
                Expanded(
                  child: FormField<String>(
                    validator: (_) => destinationSelectionnee == null
                        ? 'Destination invalide'
                        : null,
                    builder: (state) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButton<String>(
                          isExpanded: true,
                          hint: Text(
                            'Destination',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: r.sp(14),
                              color: c.couleurSecondaireA,
                            ),
                          ),
                          iconSize: r.sp(26, min: 20, max: 30),
                          value: destinationSelectionnee,
                          iconEnabledColor: c.couleurSecondaireA,
                          onChanged: departSelectionne == null
                              ? null
                              : (val) {
                                  setState(() => destinationSelectionnee = val);
                                  state.didChange(val);
                                },
                          items: listeDestinations
                              .map(
                                (v) => DropdownMenuItem(
                                  value: v,
                                  child: Text(
                                    v,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          disabledHint: Text(
                            'Destination',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: r.sp(14),
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        if (state.hasError)
                          Text(
                            state.errorText ?? '',
                            style: const TextStyle(color: Colors.red),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDateCard(dynamic c, double cardHeight, Responsive r) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0.8, 3, 0.8, 2),
      child: GestureDetector(
        onTap: () async {
          final d = await _selectionDate(context);
          if (d != null && mounted) setState(() => _dateSelectionnee = d);
        },
        child: SizedBox(
          height: cardHeight,
          width: double.infinity,
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r.r(6)),
              side: BorderSide(color: c.couleurSecondaireA),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: r.w(0.025)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            _dateSelectionnee == null
                                ? 'Sélectionner la date'
                                : DateFormat(
                                    'EEEE d MMMM y',
                                    'fr_FR',
                                  ).format(_dateSelectionnee!),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: r.sp(14),
                              color: _dateSelectionnee == null
                                  ? c.couleurSecondaireA
                                  : Colors.black,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_drop_down_outlined,
                          size: r.sp(26, min: 20, max: 30),
                          color: c.couleurSecondaireA,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.calendar_month_outlined,
                    color: c.couleurSecondaireA,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeureCard(dynamic c, double cardHeight, Responsive r) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0.8, 3, 0.8, 2),
      child: SizedBox(
        height: cardHeight,
        width: double.infinity,
        child: GestureDetector(
          onTap: () => _showHeureDeDepart(context),
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r.r(6)),
              side: BorderSide(color: c.couleurSecondaireA),
            ),
            child: Padding(
              padding: EdgeInsets.all(r.w(0.025)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            heureSelectionne ?? 'Heure de départ',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: r.sp(14),
                              color: heureSelectionne != null
                                  ? Colors.black
                                  : c.couleurSecondaireA,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_drop_down_outlined,
                          size: r.sp(26, min: 20, max: 30),
                          color: c.couleurSecondaireA,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.access_time, color: c.couleurSecondaireA),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBoutons(dynamic c, Responsive r) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 6,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ElevatedButton(
              onPressed: _isLoading ? null : _reserver,
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.r(6)),
                  side: BorderSide(color: c.couleurSecondaireA),
                ),
              ),
              child: _isLoading
                  ? SizedBox(
                      child: CircularProgressIndicator(
                        color: c.couleurSecondaireA,
                        strokeWidth: 3,
                      ),
                    )
                  : Text(
                      "Choisir une place",
                      style: TextStyle(
                        color: c.couleurPrimaireA,
                        fontFamily: 'Lora',
                        fontWeight: FontWeight.bold,
                        fontSize: r.sp(13, min: 11, max: 15),
                      ),
                    ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.autorenew),
            iconSize: r.sp(27, min: 22, max: 32),
            color: c.couleurSecondaireA,
            onPressed: _rafraichir,
          ),
          TextButton(
            onPressed: _rafraichir,
            child: Text(
              'Actualiser',
              style: TextStyle(
                color: c.couleurSecondaireA,
                fontWeight: FontWeight.bold,
                fontSize: r.sp(13, min: 11, max: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _rafraichir() {
    _viderSelections();
    chargerLesListes();
  }

  Widget _buildResume(dynamic c, Responsive r) {
    return Padding(
      padding: const EdgeInsets.only(left: 1, right: 1, top: 8, bottom: 2),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(r.r(6)),
          border: Border.all(color: c.couleurSecondaireA),
        ),
        child: Column(
          children: [
            _ligneInfo('Départ : ', departSelectionne, r),
            _ligneInfo('Destination : ', destinationSelectionnee, r),
            _ligneInfo(
              'Date de départ : ',
              _dateSelectionnee == null
                  ? ''
                  : DateFormat(
                      'EEEE d MMMM y',
                      'fr_FR',
                    ).format(_dateSelectionnee!),
              r,
            ),
            _ligneInfo('Heure de départ : ', heureSelectionne, r),
          ],
        ),
      ),
    );
  }

  Widget _ligneInfo(String label, String? valeur, Responsive r) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Lora',
              color: const Color.fromARGB(213, 158, 158, 158),
              fontWeight: FontWeight.bold,
              fontSize: r.sp(13, min: 11, max: 15),
            ),
          ),
          Expanded(
            child: Text(
              valeur ?? '',
              style: const TextStyle(fontFamily: 'Lora'),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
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
