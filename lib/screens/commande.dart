// ignore_for_file: use_build_context_synchronously

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:etv/bloc/bloc.dart';
import 'package:etv/bloc/event.dart';
import 'package:etv/authentification/pin_unlock.dart';
import 'package:etv/config/app_colors.dart';
import 'package:etv/config/config.dart';
import 'package:etv/mes_services/mesFonctions.dart';
import 'package:etv/screens/choixPlace.dart';
import 'package:etv/screens/choixPlaceVip.dart';
import 'package:etv/services/api_client.dart';

String? dateFormatee, idMois, idMoisAnnee, idAnnee;

class Commande extends StatefulWidget {
  const Commande({
    super.key,
    required this.idUtilisateur,
    required this.nom,
    required this.prenoms,
    required this.telephone,
    required this.prixDuBillet,
    required this.depart,
    required this.destination,
    this.typeVoyage = 'standard',
    this.ongletOrigine = 0,
    this.dateInitiale,
    this.heureInitiale,
  });

  final String? idUtilisateur;
  final String? nom;
  final String? prenoms;
  final String? telephone;
  final String depart;
  final String destination;
  final int prixDuBillet;
  final String typeVoyage;
  final int ongletOrigine;

  // ETV : date et heure deja choisies sur la page d'accueil (facultatives).
  // Elles pre-remplissent le formulaire ; le client peut encore les modifier.
  final DateTime? dateInitiale;
  final String? heureInitiale;

  @override
  _CommandeState createState() => _CommandeState();
}

class _CommandeState extends State<Commande> {
  final TextEditingController nomController = TextEditingController();
  final TextEditingController contactController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();

  DateTime? dateChoisie;
  late DateTime premiereDate;
  late DateTime deuxiemeDate;
  String? heureDeDepart;
  List<String> listeHeures = [];
  bool _isLoading = false;
  final formKey = GlobalKey<FormState>();

  bool get _isVip => widget.typeVoyage == 'vip';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _afficherConfirmation();
    });
    _initialiserForm();
    _recupHeuresDeDeparts();
  }

  @override
  void dispose() {
    nomController.dispose();
    contactController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  void _appliquerNbJours(int nbJours) {
    final now = DateTime.now();
    if (mounted) {
      setState(() {
        deuxiemeDate = DateTime.utc(now.year, now.month, now.day + nbJours);
      });
    }
  }

  Future<void> _chargerNbJours() async {
    try {
      final response = await ApiClient.instance.post(
        'datesDisponibles.php',
        body: {'action': 'lire'},
        timeout: const Duration(seconds: 8),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          _appliquerNbJours((data['nbJours'] as num?)?.toInt() ?? 6);
        }
      }
    } catch (_) {
      // Fallback déjà initialisé à +6 dans _initialiserForm
    }
  }

  void _initialiserForm() {
    final now = DateTime.now();
    premiereDate = DateTime.utc(now.year, now.month, now.day + 1);
    deuxiemeDate = DateTime.utc(now.year, now.month, now.day + 6); // fallback
    nomController.text = "${widget.nom!} ${widget.prenoms!}";
    contactController.text = widget.telephone!;
    listeDeVerification.clear();
    listeDesPlacesOccupees.clear();
    if (widget.dateInitiale != null) {
      _appliquerDate(widget.dateInitiale!);
    }
    _chargerNbJours(); // mise à jour asynchrone depuis le serveur
  }

  // Renseigne le champ date et les identifiants derives (meme formats que
  // _selectionDate).
  void _appliquerDate(DateTime date) {
    _dateController.text = DateFormat('EEEE d MMMM y', 'fr_FR').format(date);
    dateFormatee = DateFormat('EEEE_d_MMMM_y', 'fr_FR').format(date);
    idMois = DateFormat('MMMM', 'fr_FR').format(date);
    idMoisAnnee = DateFormat('MMMM_y', 'fr_FR').format(date);
    idAnnee = DateFormat('y', 'fr_FR').format(date);
  }

  // ── Dialog de confirmation ─────────────────────────────────────────────────
  void _afficherConfirmation() {
    final c = Config.colors;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            decoration: BoxDecoration(
              color: c.homeCardBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: c.homeBordurePetiteCarte.withValues(alpha: 0.4),
                width: 1,
              ),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c.homeAccent.withValues(alpha: 0.15),
                  ),
                  child: Icon(
                    Icons.directions_bus,
                    color: c.homeAccent,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Confirmez votre trajet',
                  style: TextStyle(
                    color: c.homeTextPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                _buildInfoRow(Icons.my_location, 'Départ', widget.depart, c),
                const SizedBox(height: 10),
                _buildInfoRow(
                  Icons.location_on,
                  'Destination',
                  widget.destination,
                  c,
                ),
                const SizedBox(height: 10),
                _buildInfoRow(
                  Icons.confirmation_number,
                  'Tarif',
                  '${widget.prixDuBillet} FCFA',
                  c,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst);
                        },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: c.homeBackground,
                          side: BorderSide(color: c.homeBordurePetiteCarte),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text(
                          'Annuler',
                          style: TextStyle(
                            color: c.homeBordurePetiteCarte,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: c.homeAccent,
                          foregroundColor: c.homeBackground,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text(
                          'Confirmer',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, dynamic c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: c.homeBackground.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, color: c.homeAccent, size: 18),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: c.homeTextPrimary, fontSize: 13)),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              color: c.homeTextPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  void _selectionDate(BuildContext context) async {
    final c = Config.colors;
    try {
      DateTime? choixDeDate = await showDatePicker(
        context: context,
        firstDate: premiereDate,
        lastDate: deuxiemeDate,
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: ColorScheme.light(
                primary: c.homeButtonPrimary,
                onPrimary: Colors.white,
                surface: Colors.white,
              ),
              datePickerTheme: DatePickerThemeData(
                dayForegroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return Colors.white;
                  }
                  if (states.contains(WidgetState.disabled)) return null;
                  // Dates disponibles → et leurs couleurs → si VIP → or ETV, sinon → bleu foncé
                  return _isVip ? c.couleurSecondaireA : c.rougeBordeau;
                }),
                dayStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
                // Couleur du cercle de sélection
                dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return _isVip ? c.couleurSecondaireA : c.homeButtonPrimary;
                  }
                  return null;
                }),
                // Cercle avec bordure colorée pour les dates actives
                dayShape: WidgetStateProperty.resolveWith((states) {
                  if (!states.contains(WidgetState.disabled) &&
                      !states.contains(WidgetState.selected)) {
                    return CircleBorder(
                      side: BorderSide(
                        color: _isVip
                            ? c.couleurSecondaireA
                            : c.homeButtonPrimary,
                        width: 1.8,
                      ),
                    );
                  }
                  return const CircleBorder();
                }),
                cancelButtonStyle: TextButton.styleFrom(
                  textStyle: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: c.authButtonDisabled,
                  ),
                ),
                confirmButtonStyle: ElevatedButton.styleFrom(
                  textStyle: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _isVip ? c.couleurSecondaireA : c.homeTextPrimary,
                  ),
                ),
              ),
              textButtonTheme: TextButtonThemeData(
                style: TextButton.styleFrom(
                  foregroundColor: c.homeButtonPrimary,
                ),
              ),
              dialogTheme: DialogThemeData(backgroundColor: Colors.white),
            ),
            child: MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(0.80)),
              child: child!,
            ),
          );
        },
      );
      if (choixDeDate != null) {
        setState(() {
          _dateController.text = DateFormat(
            'EEEE d MMMM y',
            'fr_FR',
          ).format(choixDeDate);
          dateFormatee = DateFormat(
            'EEEE_d_MMMM_y',
            'fr_FR',
          ).format(choixDeDate);
          idMois = DateFormat('MMMM', 'fr_FR').format(choixDeDate);
          idMoisAnnee = DateFormat('MMMM_y', 'fr_FR').format(choixDeDate);
          idAnnee = DateFormat('y', 'fr_FR').format(choixDeDate);
        });
      }
    } catch (error) {}
  }

  /// Demande au serveur le documentId du bon car (premier non plein).
  /// Repli : si l'appel echoue, on renvoie null -> les ecrans fabriquent
  /// le documentId du car 1 comme avant (aucune vente bloquee).
  Future<String?> _resoudreCar({
    required String depart,
    required String destination,
    required String dateResolue,
    required String heureResolue,
    required String type,
  }) async {
    try {
      final response = await ApiClient.instance.post(
        'resoudreCar.php',
        body: {
          'depart': depart,
          'destination': destination,
          'date': dateResolue,
          'heure': heureResolue,
          'type': type,
        },
        timeout: const Duration(seconds: 8),
      );
      final data = jsonDecode(response.body);
      if (data['success'] == true && data['documentId'] != null) {
        return data['documentId'].toString();
      }
    } catch (_) {
      // repli silencieux : car 1
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    final counterBloc = BlocProvider.of<BlocCompteur>(context);
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    final Color accentColor = Colors.white;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            FocusScope.of(context).unfocus();
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          backgroundColor: c.homeBackground,

          // ── AppBar ──────────────────────────────────────────────────────
          appBar: AppBar(
            backgroundColor: c.authButtonDisabled,
            iconTheme: IconThemeData(color: c.homeAccent),
            centerTitle: true,
            title: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Trajet complet (réduit si besoin, jamais tronqué)
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Départ
                          Text(
                            widget.depart,
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: screenWidth * 0.040,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            // Icon de bus
                            child: Icon(
                              Icons.airport_shuttle_sharp,
                              color: c.homeAccent,
                              size: 14,
                            ),
                          ),
                          // Destination
                          Text(
                            widget.destination,
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: screenWidth * 0.040,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_isVip) ...[
                            const SizedBox(width: 6),
                            Icon(
                              kIconeVip,
                              color: c.couleurSecondaireA,
                              size: 16,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    // Prix du billet
                    child: Text(
                      '${widget.prixDuBillet} f',
                      style: TextStyle(
                        color: c.homeAccent,
                        fontSize: screenWidth * 0.035,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Résumé trajet ─────────────────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: c.homeGrandeCarte,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: c.homeBordurePetiteCarte,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Text(
                              widget.depart,
                              style: TextStyle(
                                color: c.homeButtonPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: screenWidth * 0.038,
                              ),
                            ),
                            Text(
                              'Départ',
                              style: TextStyle(
                                color: c.homeTextPrimary.withValues(alpha: 0.5),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        Icon(
                          Icons.arrow_forward,
                          color: c.homeButtonPrimary,
                          size: 18,
                        ),
                        Column(
                          children: [
                            Text(
                              widget.destination,
                              style: TextStyle(
                                color: c.homeButtonPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: screenWidth * 0.038,
                              ),
                            ),
                            Text(
                              'Destination',
                              style: TextStyle(
                                color: c.homeTextPrimary.withValues(alpha: 0.5),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Label section ─────────────────────────────────────────
                  Text(
                    'Informations du passager',
                    style: TextStyle(
                      color: c.homeButtonPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: screenWidth * 0.040,
                    ),
                  ),

                  const SizedBox(height: 10),

                  _buildChamp(
                    controller: nomController,
                    label: 'Nom et Prénoms',
                    icone: Icons.person_outline,
                    c: c,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez entrer votre nom';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 10),

                  _buildChamp(
                    controller: contactController,
                    label: 'Contact',
                    icone: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    c: c,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez entrer votre contact';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 10),

                  _buildChampDate(c),

                  const SizedBox(height: 10),

                  _buildDropdownHeure(c),

                  const SizedBox(height: 20),

                  // ── Bouton choisir place ──────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    height: screenHeight * 0.055,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;

                              // Code secret requis avant le choix de place
                              final sessionOk = await sessionValide();
                              if (!sessionOk && mounted) {
                                bool pinSuccess = false;
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PinUnlock(
                                      apresAuthentification: () =>
                                          pinSuccess = true,
                                    ),
                                  ),
                                );
                                if (!pinSuccess || !mounted) return;
                              }

                              setState(() => _isLoading = true);
                              counterBloc.add(EventInitialise());
                              final String? docResolu = await _resoudreCar(
                                depart: widget.depart,
                                destination: widget.destination,
                                dateResolue: dateFormatee!,
                                heureResolue: heureDeDepart!,
                                type: widget.typeVoyage,
                              );
                              if (!mounted) return;
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => _isVip
                                      ? ChoixPlacesVip(
                                          idDate: dateFormatee!,
                                          id: widget.idUtilisateur!,
                                          depart: widget.depart,
                                          destination: widget.destination,
                                          nom: nomController.text,
                                          contact: contactController.text,
                                          date: _dateController.text,
                                          heure: heureDeDepart!,
                                          prixDuBillet: widget.prixDuBillet,
                                          mois: idMois!,
                                          moisAnnee: idMoisAnnee!,
                                          annee: idAnnee!,
                                          typeVoyage: widget.typeVoyage,
                                          documentId: docResolu,
                                        )
                                      : ChoixPlaces(
                                          idDate: dateFormatee!,
                                          id: widget.idUtilisateur!,
                                          depart: widget.depart,
                                          destination: widget.destination,
                                          nom: nomController.text,
                                          contact: contactController.text,
                                          date: _dateController.text,
                                          heure: heureDeDepart!,
                                          prixDuBillet: widget.prixDuBillet,
                                          mois: idMois!,
                                          moisAnnee: idMoisAnnee!,
                                          annee: idAnnee!,
                                          typeVoyage: widget.typeVoyage,
                                          documentId: docResolu,
                                        ),
                                ),
                              ).then((_) => setState(() => _isLoading = false));
                            },
                      icon: _isLoading
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                color: c.homeAccent,
                                strokeWidth: 2,
                              ),
                            )
                          : Icon(
                              Icons.event_seat_outlined,
                              color: c.homeAccent,
                              size: 18,
                            ),
                      label: Text(
                        _isLoading ? 'Chargement...' : 'Choisir une place',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isLoading
                            ? c.authButtonDisabled.withValues(alpha: 0.5)
                            : c.authButtonDisabled,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChamp({
    required TextEditingController controller,
    required String label,
    required IconData icone,
    required dynamic c,
    TextInputType keyboardType = TextInputType.text,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      cursorColor: c.homeButtonPrimary,
      style: TextStyle(color: c.homeTextPrimary, fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: c.homeTextPrimary.withValues(alpha: 0.8),
          fontSize: 15,
        ),
        prefixIcon: Icon(icone, color: c.homeButtonPrimary, size: 18),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 10,
          horizontal: 12,
        ),
        filled: true,
        fillColor: c.homeGrandeCarte,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: c.homeBordurePetiteCarte.withValues(alpha: 0.4),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: c.homeBordurePetiteCarte.withValues(alpha: 0.3),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.homeButtonPrimary, width: 1.5),
        ),
      ),
      validator: validator,
    );
  }

  Widget _buildChampDate(dynamic c) {
    return TextFormField(
      controller: _dateController,
      readOnly: true,
      cursorColor: c.homeButtonPrimary,
      style: TextStyle(color: c.homeTextPrimary, fontSize: 15),
      onTap: () => _selectionDate(context),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Veuillez choisir une date';
        return null;
      },
      decoration: InputDecoration(
        labelText: 'Date de départ',
        labelStyle: TextStyle(
          color: c.homeTextPrimary.withValues(alpha: 0.8),
          fontSize: 15,
        ),
        prefixIcon: Icon(
          Icons.calendar_month_outlined,
          color: c.homeButtonPrimary,
          size: 18,
        ),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 10,
          horizontal: 12,
        ),
        filled: true,
        fillColor: c.homeGrandeCarte,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: c.homeBordurePetiteCarte.withValues(alpha: 0.4),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: c.homeBordurePetiteCarte.withValues(alpha: 0.3),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.homeButtonPrimary, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildDropdownHeure(dynamic c) {
    return DropdownButtonFormField<String>(
      initialValue: heureDeDepart,
      dropdownColor: c.homeCardBackground,
      iconEnabledColor: c.homeButtonPrimary,
      style: TextStyle(color: c.homeTextPrimary, fontSize: 15),
      onChanged: (value) => setState(() => heureDeDepart = value),
      validator: (value) {
        if (value == null) return 'Veuillez choisir une heure de départ';
        return null;
      },
      decoration: InputDecoration(
        labelText: 'Heure de départ',
        labelStyle: TextStyle(
          color: c.homeTextPrimary.withValues(alpha: 0.8),
          fontSize: 13,
        ),
        prefixIcon: Icon(
          Icons.access_time_outlined,
          color: c.homeButtonPrimary,
          size: 18,
        ),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 10,
          horizontal: 12,
        ),
        filled: true,
        fillColor: c.homeGrandeCarte,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: c.homeBordurePetiteCarte.withValues(alpha: 0.4),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: c.homeBordurePetiteCarte.withValues(alpha: 0.3),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.homeButtonPrimary, width: 1.5),
        ),
      ),
      items: listeHeures.map((String h) {
        return DropdownMenuItem<String>(
          value: h,
          child: Text(
            h,
            style: TextStyle(
              color: c.homeTextPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _recupHeuresDeDeparts() async {
    try {
      final response = await ApiClient.instance.post(
        'recuperationHeure.php',
        body: {'type': widget.typeVoyage},
        timeout: const Duration(seconds: 10),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['heures'] != null) {
          // Récupérer les heures
          List<String> heures = List<String>.from(
            data['heures'].map(
              (heure) => formaterHeure(heure['heure'] as String),
            ),
          );

          // TRI CHRONOLOGIQUE DES HEURES
          heures.sort((a, b) {
            // Convertir "08:00" ou "8:00" en minutes pour comparer
            int minutesA = _heureEnMinutes(a);
            int minutesB = _heureEnMinutes(b);
            return minutesA.compareTo(minutesB);
          });

          if (mounted) {
            setState(() {
              listeHeures = heures;
              // ETV : heure choisie sur l'accueil, si elle existe toujours.
              if (heureDeDepart == null &&
                  widget.heureInitiale != null &&
                  heures.contains(widget.heureInitiale)) {
                heureDeDepart = widget.heureInitiale;
              }
            });
          }
        }
      }
    } catch (e) {
      afficherErreur(context, e);
    }
  }

  // Fonction helper pour convertir une heure en minutes
  int _heureEnMinutes(String heure) {
    final parts = heure.split(':');
    int h = int.tryParse(parts[0]) ?? 0;
    int m = int.tryParse(parts[1]) ?? 0;
    return h * 60 + m;
  }
}
