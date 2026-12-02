// ignore_for_file: use_build_context_synchronously

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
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

  // Accent du parcours : or ETV pour VIP, rouge ETV pour standard.
  Color get _accent => _isVip
      ? Config.colors.couleurSecondaireA
      : Config.colors.homeButtonPrimary;
  Color get _texte => Config.colors.homeTextPrimary;
  Color get _texteDoux => Config.colors.homeTextPrimary.withValues(alpha: 0.6);
  Color get _bordure =>
      Config.colors.homeBordurePetiteCarte.withValues(alpha: 0.4);

  TextStyle _etiquette(double taille, [Color? couleur]) => TextStyle(
    color: couleur ?? _texteDoux,
    fontSize: taille,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.2,
  );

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

  // Dialog de confirmation du trajet.
  void _afficherConfirmation() {
    final c = Config.colors;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            decoration: BoxDecoration(
              color: c.homeCardBackground,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _bordure),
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
                    color: _accent.withValues(alpha: 0.12),
                    border: Border.all(color: _accent.withValues(alpha: 0.45)),
                  ),
                  child: Icon(
                    _isVip ? kIconeVip : Icons.directions_bus_outlined,
                    color: _accent,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Confirmez votre trajet',
                  style: TextStyle(
                    color: _texte,
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 20),
                _buildInfoRow(Icons.my_location, 'Départ', widget.depart),
                const SizedBox(height: 10),
                _buildInfoRow(
                  Icons.location_on_outlined,
                  'Destination',
                  widget.destination,
                ),
                const SizedBox(height: 10),
                _buildInfoRow(
                  Icons.confirmation_number_outlined,
                  'Tarif',
                  '${widget.prixDuBillet} FCFA',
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
                          foregroundColor: _texteDoux,
                          side: BorderSide(color: c.homeBordurePetiteCarte),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          'Annuler',
                          style: TextStyle(color: _texteDoux, fontSize: 15),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text(
                          'Confirmer',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Config.colors.homeBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _bordure),
      ),
      child: Row(
        children: [
          Icon(icon, color: _accent, size: 18),
          const SizedBox(width: 10),
          Text(label.toUpperCase(), style: _etiquette(10.5)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _texte,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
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
          // Le trajet et le prix sont dans la carte ci-dessous.
          // Couleurs d'origine de la barre ETV ; le trajet est dans l'encadré.
          appBar: AppBar(
            backgroundColor: c.authButtonDisabled,
            surfaceTintColor: Colors.transparent,
            centerTitle: true,
            iconTheme: IconThemeData(color: c.homeAccent),
            title: Text(
              'ETV',
              style: GoogleFonts.sora(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: 3,
                color: Colors.white,
              ),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCarteTrajet(screenWidth),
                  const SizedBox(height: 22),
                  Text('INFORMATIONS DU PASSAGER', style: _etiquette(11)),
                  const SizedBox(height: 12),
                  _buildChamp(
                    controller: nomController,
                    label: 'Nom et Prénoms',
                    icone: Icons.person_outline,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez entrer votre nom';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildChamp(
                    controller: contactController,
                    label: 'Contact',
                    icone: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez entrer votre contact';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 22),
                  Text('VOTRE DÉPART', style: _etiquette(11)),
                  const SizedBox(height: 12),
                  _buildChampDate(),
                  const SizedBox(height: 12),
                  _buildDropdownHeure(),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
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
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.event_seat_outlined,
                              color: Colors.white,
                              size: 20,
                            ),
                      label: Text(
                        _isLoading ? 'Chargement...' : 'Choisir une place',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: _accent.withValues(
                          alpha: 0.75,
                        ),
                        disabledForegroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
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

  Widget _pilule(Widget enfant) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _accent.withValues(alpha: 0.45)),
      ),
      child: enfant,
    );
  }

  Widget _buildCarteTrajet(double screenWidth) {
    Widget ville(String nom, String etiquette, CrossAxisAlignment align) {
      return Expanded(
        child: Column(
          crossAxisAlignment: align,
          children: [
            Text(etiquette, style: _etiquette(10)),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                nom,
                style: TextStyle(
                  color: _texte,
                  fontSize: screenWidth * 0.05,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Config.colors.homeCardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _bordure),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _pilule(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isVip ? kIconeVip : Icons.directions_bus_outlined,
                      size: 14,
                      color: _accent,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _isVip ? 'VIP' : 'STANDARD',
                      style: _etiquette(10, _accent),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              _pilule(
                Text(
                  '${widget.prixDuBillet} FCFA',
                  style: TextStyle(
                    color: _accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ville(widget.depart, 'DÉPART', CrossAxisAlignment.start),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: _accent,
                  size: 22,
                ),
              ),
              ville(widget.destination, 'DESTINATION', CrossAxisAlignment.end),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(String label, IconData icone) {
    OutlineInputBorder bord(Color couleur, [double largeur = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: couleur, width: largeur),
        );
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: _texteDoux,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      floatingLabelStyle: TextStyle(color: _accent, fontSize: 13),
      prefixIcon: Icon(icone, color: _accent, size: 19),
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      filled: true,
      fillColor: Config.colors.homeCardBackground,
      border: bord(_bordure),
      enabledBorder: bord(_bordure),
      focusedBorder: bord(_accent, 1.5),
    );
  }

  TextStyle get _styleSaisie =>
      TextStyle(color: _texte, fontSize: 15, fontWeight: FontWeight.w500);

  Widget _buildChamp({
    required TextEditingController controller,
    required String label,
    required IconData icone,
    TextInputType keyboardType = TextInputType.text,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      cursorColor: _accent,
      style: _styleSaisie,
      decoration: _decoration(label, icone),
      validator: validator,
    );
  }

  Widget _buildChampDate() {
    return TextFormField(
      controller: _dateController,
      readOnly: true,
      cursorColor: _accent,
      style: _styleSaisie,
      onTap: () => _selectionDate(context),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Veuillez choisir une date';
        return null;
      },
      decoration: _decoration('Date de départ', Icons.calendar_month_outlined),
    );
  }

  Widget _buildDropdownHeure() {
    return DropdownButtonFormField<String>(
      initialValue: heureDeDepart,
      dropdownColor: Config.colors.homeCardBackground,
      borderRadius: BorderRadius.circular(16),
      iconEnabledColor: _accent,
      style: _styleSaisie,
      onChanged: (value) => setState(() => heureDeDepart = value),
      validator: (value) {
        if (value == null) return 'Veuillez choisir une heure de départ';
        return null;
      },
      decoration: _decoration('Heure de départ', Icons.access_time_outlined),
      items: listeHeures.map((String h) {
        return DropdownMenuItem<String>(
          value: h,
          child: Text(h, style: TextStyle(color: _texte, fontSize: 15)),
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
