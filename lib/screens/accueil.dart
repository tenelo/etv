import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:etv/authentification/connection.dart';
import 'package:etv/bloc/bloc.dart';
import 'package:etv/bloc/event.dart';
import 'package:etv/config/config.dart';
import 'package:etv/config/responsive.dart';
import 'package:etv/models/mesfonctions.dart';
import 'package:etv/models/models.dart';
import 'package:etv/screens/choixPlace.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

DateTime? _dateActuelleAccueil = DateTime.now();
DateTime? _dateDemainAccueil = DateTime.utc(
  _dateActuelleAccueil!.year,
  _dateActuelleAccueil!.month,
  _dateActuelleAccueil!.day + 1,
);
DateTime? _dateApresDemainAccueil = DateTime.utc(
  _dateActuelleAccueil!.year,
  _dateActuelleAccueil!.month,
  _dateActuelleAccueil!.day + 2,
);
String? dateFormatee, idMois, idMoisAnnee, idAnnee;

class Accueil extends StatefulWidget {
  const Accueil({super.key});

  @override
  State<Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<Accueil> {
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();

  String? heureSelectionne;
  List<String> listeHeures = [];
  List<String> listeDeparts = [];
  List<String> listeDestinations = [];

  String? departSelectionne;
  String? destinationSelectionnee;
  DateTime? _dateSelectionnee;
  Map<String, dynamic>? userData;
  int? prix;
  bool _isLoading = false;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _mettreAJourDestinations();
    chargerLesListes();
  }

  void chargerLesListes() async {
    List<String> departs = await recupererDeparts();
    List<String> heures = await recupererHeuresDeparts();
    setState(() {
      listeDeparts = departs;
      listeHeures = heures;
    });
  }

  Future<Map<String, dynamic>?> _informationsUtilisateur() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('utilisateurs')
          .doc(user.uid)
          .get();
      if (!doc.exists) return null;
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      int points = data['points'] ?? 0;
      if (points == 0) {
        if (mounted) {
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
        return null;
      }
      return {
        'nom': data['nom'] ?? '',
        'prenoms': data['prenoms'] ?? '',
        'telephone': data['telephone'] ?? '',
      };
    } catch (_) {
      return null;
    }
  }

  Future<void> _recuperationAffectationPrix() async {
    try {
      final response = await Connexion.appelHTTP(
        'tarifsAxes_et_infos_gare.php',
        body: {'type': 'tarifs'},
      );
      if (response['success'] == true) {
        final axes = response['axes'] as List<dynamic>? ?? [];
        setState(() {
          prixDesBillets.clear();
          for (final item in axes) {
            if (item is Map<String, dynamic>) {
              final axe = item['axe']?.toString() ?? '';
              final prix = item['prix'];
              if (axe.isNotEmpty && prix is int) {
                prixDesBillets[axe] = prix;
              }
            }
          }
        });
      }
    } catch (_) {}
  }

  Future<DateTime?> _selectionDate(BuildContext context) async {
    try {
      DateTime? choix = await showDatePicker(
        helpText: 'Sélectionner la date de départ',
        context: context,
        firstDate: _dateDemainAccueil!,
        lastDate: _dateApresDemainAccueil!,
      );
      if (choix != null) {
        setState(() {
          _dateController.text = DateFormat(
            'EEEE d MMMM y',
            'fr_FR',
          ).format(choix);
          dateFormatee = DateFormat('EEEE_d_MMMM_y', 'fr_FR').format(choix);
          idMois = DateFormat('MMMM', 'fr_FR').format(choix);
          idMoisAnnee = DateFormat('MMMM_y', 'fr_FR').format(choix);
          idAnnee = DateFormat('y', 'fr_FR').format(choix);
        });
      }
      return choix;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    final counterBloc = BlocProvider.of<BlocCompteur>(context);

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
                                _buildTrajetCard(c, counterBloc, cardHeight, r),
                                _buildDateCard(c, cardHeight, r),
                                _buildHeureCard(c, cardHeight, r),
                                _buildBoutons(c, counterBloc, r),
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

  Widget _buildTrajetCard(
    dynamic c,
    BlocCompteur counterBloc,
    double cardHeight,
    Responsive r,
  ) {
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
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Départ invalide' : null,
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
                            if (val != destinationSelectionnee) {
                              setState(() {
                                departSelectionne = val;
                                _mettreAJourDestinations();
                                state.didChange(val);
                              });
                            } else {
                              _verifierDepart();
                            }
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
                    validator: (v) => (v == null || v.isEmpty)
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
                              : (val) => setState(() {
                                  destinationSelectionnee = val;
                                  state.didChange(val);
                                  _verifierDestination();
                                }),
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
          if (d != null) setState(() => _dateSelectionnee = d);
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

  Widget _buildBoutons(dynamic c, BlocCompteur counterBloc, Responsive r) {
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
              onPressed: _isLoading
                  ? null
                  : () async {
                      if (!_formKey.currentState!.validate()) return;
                      setState(() => _isLoading = true);
                      counterBloc.add(EventInitialise());
                      listeDesPlacesChoisies.clear();
                      try {
                        final user = FirebaseAuth.instance.currentUser;
                        if (user != null) {
                          final data = await _informationsUtilisateur();
                          if (data == null) return;
                          setState(() {
                            userData = data;
                            _nomController.text =
                                "${data['nom']} ${data['prenoms']}";
                            _contactController.text = data['telephone'];
                          });
                          await _recuperationAffectationPrix();
                          final cle =
                              "$departSelectionne $destinationSelectionnee";
                          if (prixDesBillets.containsKey(cle)) {
                            prix = prixDesBillets[cle];
                            _afficherConfirmation();
                          } else {
                            throw Exception('Axe non configuré');
                          }
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const Login()),
                          );
                        }
                      } catch (_) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'L\'axe sélectionné n\'est pas configuré',
                              ),
                            ),
                          );
                        }
                      } finally {
                        if (mounted) setState(() => _isLoading = false);
                      }
                    },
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
    setState(() {
      departSelectionne = null;
      destinationSelectionnee = null;
      _dateSelectionnee = null;
      heureSelectionne = null;
      _dateController.clear();
      chargerLesListes();
    });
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
    if (selectedHour != null) setState(() => heureSelectionne = selectedHour);
  }

  void _afficherConfirmation() {
    final c = Config.colors;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          "Confirmez votre trajet",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: c.couleurPrimaireA,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _rowConfirmation('Départ : ', departSelectionne),
              const SizedBox(height: 8),
              _rowConfirmation('Destination : ', destinationSelectionnee),
              const SizedBox(height: 8),
              _rowConfirmation('Tarif : ', '$prix f'),
              const SizedBox(height: 8),
              _rowConfirmation('Date de départ : ', _dateController.text),
              const SizedBox(height: 8),
              _rowConfirmation('Heure de départ : ', heureSelectionne),
              Row(
                children: [
                  const Text(
                    'Passager : ',
                    style: TextStyle(
                      fontFamily: 'Lora',
                      color: Color.fromARGB(213, 158, 158, 158),
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Expanded(
                    child: _construireTextField(
                      controller: _nomController,
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Veuillez entrer votre nom'
                          : null,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Text(
                    'Téléphone : ',
                    style: TextStyle(
                      fontFamily: 'Lora',
                      color: Color.fromARGB(213, 158, 158, 158),
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Expanded(
                    child: _construireTextField(
                      controller: _contactController,
                      keyboardType: TextInputType.phone,
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Veuillez entrer votre téléphone'
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Annuler',
                  style: TextStyle(color: c.couleurSecondaireA),
                ),
              ),
              TextButton(
                onPressed: () async {
                  if (_isLoading) return;
                  setState(() => _isLoading = true);
                  context.read<BlocCompteur>().add(EventInitialise());
                  final user = FirebaseAuth.instance.currentUser;
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChoixPlaces(
                        idDate: dateFormatee!,
                        id: user!.uid,
                        depart: departSelectionne!,
                        destination: destinationSelectionnee!,
                        nom: _nomController.text,
                        contact: _contactController.text,
                        date: _dateController.text,
                        heure: heureSelectionne!,
                        prixDuBillet: prix!,
                        mois: idMois!,
                        moisAnnee: idMoisAnnee!,
                        annee: idAnnee!,
                        typeVoyage: 'standard',
                      ),
                    ),
                  );
                  setState(() => _isLoading = false);
                },
                child: Text(
                  'OK',
                  style: TextStyle(color: c.couleurSecondaireA),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rowConfirmation(String label, String? valeur) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Lora',
            color: Color.fromARGB(213, 158, 158, 158),
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              valeur ?? '',
              style: const TextStyle(fontFamily: 'Lora'),
            ),
          ),
        ),
      ],
    );
  }

  void _mettreAJourDestinations() {
    if (departSelectionne != null &&
        destinationSelectionnee == departSelectionne) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Center(
            child: Text(
              'Attention',
              style: TextStyle(color: Config.colors.couleurPrimaireA),
            ),
          ),
          content: const Text(
            'La destination ne peut pas être identique au départ.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'OK',
                style: TextStyle(color: Config.colors.couleurSecondaireA),
              ),
            ),
          ],
        ),
      );
    } else {
      setState(() {
        if (departSelectionne != null) {
          recupererDestinationsDesAxes(
            departSelectionne!,
          ).then((v) => setState(() => listeDestinations = v));
        } else {
          chargerLesListes();
        }
      });
    }
  }

  void _verifierDestination() {
    if (destinationSelectionnee == departSelectionne) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Center(
            child: Text(
              'Attention',
              style: TextStyle(color: Config.colors.couleurPrimaireA),
            ),
          ),
          content: const Text(
            'La destination ne peut pas être identique au départ.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() {
                  departSelectionne = null;
                  destinationSelectionnee = null;
                  chargerLesListes();
                });
                Navigator.of(context).pop();
              },
              child: Text(
                'OK',
                style: TextStyle(color: Config.colors.couleurSecondaireA),
              ),
            ),
          ],
        ),
      );
    }
  }

  void _verifierDepart() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Center(
          child: Text(
            'Attention',
            style: TextStyle(color: Config.colors.couleurPrimaireA),
          ),
        ),
        content: const Text(
          'Le départ et la destination ne peuvent pas être identiques.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                destinationSelectionnee = null;
                chargerLesListes();
              });
              Navigator.of(context).pop();
            },
            child: Text(
              'OK',
              style: TextStyle(color: Config.colors.couleurSecondaireA),
            ),
          ),
        ],
      ),
    );
  }
}

TextFormField _construireTextField({
  required TextEditingController controller,
  TextInputType keyboardType = TextInputType.text,
  required String? Function(String?) validator,
}) {
  return TextFormField(
    style: const TextStyle(fontFamily: 'Lora', fontSize: 14),
    controller: controller,
    keyboardType: keyboardType,
    decoration: InputDecoration(
      labelStyle: TextStyle(
        fontWeight: FontWeight.bold,
        color: Config.colors.bleuFonce,
      ),
      enabledBorder: const UnderlineInputBorder(),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: Config.colors.couleurSecondaireA),
      ),
      border: UnderlineInputBorder(
        borderSide: BorderSide(color: Config.colors.bleuFonce),
      ),
    ),
    validator: validator,
  );
}
