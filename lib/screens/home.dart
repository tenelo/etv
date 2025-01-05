import 'package:etv/config/config.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:text_scroll/text_scroll.dart';

DateTime? dateActuelle = DateTime.now();
DateTime? aujourdhui =
    DateTime.utc(dateActuelle!.year, dateActuelle!.month, dateActuelle!.day);
DateTime? dateDemain = DateTime.utc(
    dateActuelle!.year, dateActuelle!.month, dateActuelle!.day + 1);
DateTime? dateApresDemain = DateTime.utc(
    dateActuelle!.year, dateActuelle!.month, dateActuelle!.day + 2);
var idDate;
var idMoisAnnee;
var idAnnee;

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final TextEditingController _dateController = TextEditingController();

  DateTime? dateChoisie;
  String? heureSelectionne;
  TimeOfDay? heureChoisie;
  List<String> listeHeures = ['07:30', '08:00', '10:00', '19:00'];
  List<String> listeDeparts = [
    'Ouangolodougou',
    'Ferké',
    'Bouaké',
    'Yamoussoukro',
    'Abidjan'
  ];
  List<String> listeDestinations = [
    'Ouangolodougou',
    'Ferké',
    'Tafiré',
    'Niakara',
    'Katiola',
    'Bouaké',
    'Yamoussoukro',
    'Abidjan'
  ];
  String? departSelectionne;
  String? destinationSelectionnee;
  bool _isLoading = false;
  DateTime? _dateSelectionnee;
  TimeOfDay? heureSelectionnee;

  @override
  void initState() {
    super.initState();
    // Initialisez la liste des destinations en fonction de la liste des départs
    _mettreAJourDestinations();
  }

  void _mettreAJourDestinations() {
    // Vérifie si le départ sélectionné est identique à la destination
    if (departSelectionne != null &&
        destinationSelectionnee == departSelectionne) {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Center(
              child: Text(
                'Attentions',
                style: TextStyle(color: Config.colors.couleurPrimaireA),
              ),
            ),
            content:
                Text('La destination ne peut pas être identique au départ.'),
            actions: <Widget>[
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop(); // Ferme le pop-up
                },
                child: Text(
                  'OK',
                  style: TextStyle(color: Config.colors.couleurSecondaireA),
                ),
              ),
            ],
          );
        },
      );
    } else {
      // Si le départ et la destination sont différents, mettre à jour la liste des destinations
      setState(() {
        if (departSelectionne != null) {
          listeDestinations = listeDestinations
              .where((destination) => destination != departSelectionne)
              .toList();
        } else {
          // Réinitialisez la liste des destinations si aucun départ n'est sélectionné
          listeDestinations = [
            'Ouangolodougou',
            'Ferké',
            'Tafiré',
            'Niakara',
            'Katiola',
            'Bouaké',
            'Yamoussoukro',
            'Abidjan'
          ];
        }
      });
    }
  }

  void _verifierDestination() {
    if (destinationSelectionnee == departSelectionne) {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Center(
              child: Text(
                'Attentions',
                style: TextStyle(color: Config.colors.couleurPrimaireA),
              ),
            ),
            content:
                Text('La destination ne peut pas être identique au départ.'),
            actions: <Widget>[
              TextButton(
                onPressed: () {
                  setState(() {
                    // Réinitialiser les sélections de départ et destination
                    departSelectionne = null;
                    destinationSelectionnee = null;

                    // Réinitialiser les listes de départ et destination
                    listeDeparts = [
                      'Ouangolodougou',
                      'Ferké',
                      'Bouaké',
                      'Yamoussoukro',
                      'Abidjan'
                    ];

                    listeDestinations = [
                      'Ouangolodougou',
                      'Ferké',
                      'Tafiré',
                      'Niakara',
                      'Katiola',
                      'Bouaké',
                      'Yamoussoukro',
                      'Abidjan'
                    ];
                  });

                  Navigator.of(context).pop(); // Fermer le pop-up
                },
                child: Text(
                  'OK',
                  style: TextStyle(color: Config.colors.couleurSecondaireA),
                ),
              ),
            ],
          );
        },
      );
    } else {
      // Si la destination et le départ sont différents, continuer normalement
      // Logique pour continuer le traitement ici si nécessaire
    }
  }

  void _verifierDepart() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Center(
            child: Text(
              'Attentions',
              style: TextStyle(color: Config.colors.couleurPrimaireA),
            ),
          ),
          content: Text(
              'Le départ et la destination ne peuvent pas être identiques.'),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                // Ferme le pop-up et réinitialise la destination
                setState(() {
                  destinationSelectionnee = null; // Efface la destination
                  listeDestinations = [
                    'Ouangolodougou',
                    'Ferké',
                    'Tafiré',
                    'Niakara',
                    'Katiola',
                    'Bouaké',
                    'Yamoussoukro',
                    'Abidjan'
                  ]; // Réinitialise la liste des destinations
                });
                Navigator.of(context).pop(); // Ferme le pop-up
              },
              child: Text(
                'OK',
                style: TextStyle(color: Config.colors.couleurSecondaireA),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<DateTime?> _selectionDate(BuildContext context) async {
    try {
      DateTime? choixDeDate = await showDatePicker(
        helpText: 'Sélectionner la date de départ',
        context: context,
        firstDate: dateDemain!,
        lastDate: dateApresDemain!,
      );
      if (choixDeDate != null) {
        setState(() {
          _dateController.text =
              DateFormat('EEEE d MMMM y', 'fr_FR').format(choixDeDate);
        });
        idDate = DateFormat('EEEE_d_MMMM_y', 'fr_FR').format(choixDeDate);
        idMoisAnnee = DateFormat('MMMM_y', 'fr_FR').format(choixDeDate);
        idAnnee = DateFormat('y', 'fr_FR').format(choixDeDate);
      }
      return choixDeDate;
    } catch (error) {
      print("Erreur lors de la sélection de la date: $error");
      return null;
    }
  }

  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        iconTheme: IconThemeData(color: Config.colors.couleurSecondaireA),
        elevation: 1.0,
        shadowColor: Colors.white,
        centerTitle: true,
        title: TextScroll(
          '          LA COMPAGNIE QUI VOUS RASSURE          ',
          style: TextStyle(
            color: Config.colors.couleurSecondaireA,
            fontWeight: FontWeight.w600,
            fontSize: 16,
            fontFamily: 'Lora',
          ),
          intervalSpaces: 20,
          delayBefore: Durations.long4,
          velocity: const Velocity(pixelsPerSecond: Offset(45, 0)),
        ),
        backgroundColor: Config.colors.couleurPrimaireA,
      ),
      drawer: Drawer(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  DrawerHeader(
                    decoration: BoxDecoration(
                        // color: Config.colors.bleuFonce2,
                        ),
                    child: Center(
                      child: Container(
                        width: 120.0,
                        height: 120.0,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Config.colors.couleurPrimaireA,
                            width: 3.0,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            'ETV',
                            style: TextStyle(
                              color: Config.colors.couleurSecondaireA,
                              fontSize: 24,
                              fontFamily: 'Playfair Display',
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.perm_identity_outlined,
                      color: Config.colors.couleurSecondaireB,
                    ),
                    title: Text(
                      'Profil',
                      style: TextStyle(
                        color: Config.colors.couleurSecondaireB,
                        fontFamily: 'Lobster',
                      ),
                    ),
                    onTap: () {},
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.notification_add_outlined,
                      color: Config.colors.couleurSecondaireB,
                    ),
                    title: Text(
                      'Notification',
                      style: TextStyle(
                        color: Config.colors.couleurSecondaireB,
                        fontFamily: 'Lobster',
                      ),
                    ),
                    onTap: () {},
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.receipt_long_outlined,
                      color: Config.colors.couleurSecondaireB,
                    ),
                    title: Text(
                      'Termes et Conditions',
                      style: TextStyle(
                        color: Config.colors.couleurSecondaireB,
                        fontFamily: 'Lobster',
                      ),
                    ),
                    onTap: () {},
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.lightbulb_outlined,
                      color: Config.colors.couleurSecondaireB,
                    ),
                    title: Text(
                      'Suggestions',
                      style: TextStyle(
                        color: Config.colors.couleurSecondaireB,
                        fontFamily: 'Lobster',
                      ),
                    ),
                    onTap: () async {},
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.power_settings_new,
                      color: Config.colors.couleurSecondaireB,
                    ),
                    title: Text(
                      'Déconnexion',
                      style: TextStyle(
                        color: Config.colors.couleurSecondaireB,
                        fontFamily: 'Lobster',
                      ),
                    ),
                    // onTap: () => deconnexion(context),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: Icon(
                Icons.info_outlined,
                color: Config.colors.couleurSecondaireB,
              ),
              title: Text(
                'À propos du développeur',
                style: TextStyle(
                  color: Config.colors.couleurSecondaireB,
                  fontFamily: 'Lobster',
                ),
              ),
              onTap: () {},
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          Container(
            color: Config.colors.couleurPrimaireA,
            width: MediaQuery.of(context).size.width,
            height: MediaQuery.of(context).size.height * 0.25,
            child: Padding(
              padding: const EdgeInsets.only(top: 25.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text(
                    "E T V",
                    style: TextStyle(
                        wordSpacing: 15,
                        letterSpacing: 5,
                        fontSize: 40,
                        fontFamily: 'Playfair Display',
                        color: Config.colors.couleurSecondaireA),
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(
                    left: 14, top: 20.0, right: 14, bottom: 20),
                child: Form(
                  key: _formKey,
                  child: Center(
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height * 0.75,
                      child: Card(
                        child: Column(
                          children: [
                            SizedBox(height: 20),
                            // TRAJET
                            Padding(
                              padding: const EdgeInsets.only(
                                  left: 8.0, top: 4.0, right: 8.0, bottom: 2.0),
                              child: SizedBox(
                                height: 78,
                                width: double.infinity,
                                child: Card(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                    side: BorderSide(
                                      color: Config.colors.couleurSecondaireA,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceAround,
                                    children: [
                                      // FormField pour DropdownButton de départ
                                      FormField<String>(
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return 'Départ invalide';
                                          }
                                          return null;
                                        },
                                        builder:
                                            (FormFieldState<String> state) {
                                          return Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              DropdownButton<String>(
                                                hint: Text(
                                                  'Sélectionner Depart',
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    color: Config.colors
                                                        .couleurSecondaireA,
                                                  ),
                                                ),
                                                iconSize: 26,
                                                value: departSelectionne,
                                                iconEnabledColor: Config
                                                    .colors.couleurSecondaireA,
                                                onChanged: (String? _depart) {
                                                  if (_depart !=
                                                      destinationSelectionnee) {
                                                    // Si le départ sélectionné est différent de la destination
                                                    setState(() {
                                                      departSelectionne =
                                                          _depart;
                                                      _mettreAJourDestinations();
                                                      state.didChange(
                                                          _depart); // Notifie le changement
                                                    });
                                                  } else {
                                                    // Si le départ sélectionné est identique à la destination, affiche le pop-up et empêche la sélection
                                                    _verifierDepart();
                                                  }
                                                },
                                                items: listeDeparts.map<
                                                        DropdownMenuItem<
                                                            String>>(
                                                    (String value) {
                                                  return DropdownMenuItem<
                                                      String>(
                                                    value: value,
                                                    child: Text(value),
                                                  );
                                                }).toList(),
                                              ),
                                              if (state.hasError)
                                                Text(
                                                  state.errorText ?? '',
                                                  style: TextStyle(
                                                      color: Colors.red),
                                                ),
                                            ],
                                          );
                                        },
                                      ),
                                      Icon(
                                        color: Config.colors.couleurSecondaireA,
                                        Icons.airport_shuttle_sharp,
                                        size: 22,
                                      ),
                                      // FormField pour DropdownButton de destination
                                      FormField<String>(
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return 'Destination invalide';
                                          }
                                          return null;
                                        },
                                        builder:
                                            (FormFieldState<String> state) {
                                          return Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              DropdownButton<String>(
                                                hint: Text(
                                                  'Destination',
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    color: Config.colors
                                                        .couleurSecondaireA,
                                                  ),
                                                ),
                                                iconSize: 26,
                                                value: destinationSelectionnee,
                                                iconEnabledColor: Config
                                                    .colors.couleurSecondaireA,
                                                onChanged: departSelectionne ==
                                                        null
                                                    ? null // Désactive le DropdownButton si aucun départ sélectionné
                                                    : (String? _destination) {
                                                        setState(() {
                                                          destinationSelectionnee =
                                                              _destination;
                                                          state.didChange(
                                                              _destination); // Notifie le changement
                                                          _verifierDestination(); // Appelle la fonction pour vérifier la destination
                                                        });
                                                      },
                                                items: listeDestinations.map<
                                                        DropdownMenuItem<
                                                            String>>(
                                                    (String value) {
                                                  return DropdownMenuItem<
                                                      String>(
                                                    value: value,
                                                    child: Text(value),
                                                  );
                                                }).toList(),
                                                disabledHint: Text(
                                                  'Destination',
                                                  style: TextStyle(
                                                      fontSize: 14,
                                                      color: Colors
                                                          .grey), // Grisé quand désactivé
                                                ),
                                              ),
                                              if (state.hasError)
                                                Text(
                                                  state.errorText ?? '',
                                                  style: TextStyle(
                                                      color: Colors.red),
                                                ),
                                            ],
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // DATE
                            Padding(
                              padding: const EdgeInsets.only(
                                  left: 8.0, top: 4.0, right: 8.0, bottom: 2.0),
                              child: GestureDetector(
                                onTap: () async {
                                  DateTime? selectedDate =
                                      await _selectionDate(context);
                                  if (selectedDate != null) {
                                    setState(() {
                                      _dateSelectionnee = selectedDate;
                                    });
                                  }
                                },
                                child: SizedBox(
                                  height: 78,
                                  width: double.infinity,
                                  child: Card(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                      side: BorderSide(
                                        color: Config.colors.couleurSecondaireA,
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8.0),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            _dateSelectionnee == null
                                                ? 'Sélectionner la date'
                                                : DateFormat('EEEE d MMMM y',
                                                        'fr_FR')
                                                    .format(_dateSelectionnee!),
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: _dateSelectionnee == null
                                                  ? Config
                                                      .colors.couleurSecondaireA
                                                  : Colors.black,
                                            ),
                                          ),
                                          Icon(
                                            Icons.calendar_month_outlined,
                                            color: Config
                                                .colors.couleurSecondaireA,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            /*  // DATE
                            Padding(
                              padding: const EdgeInsets.only(
                                  left: 8.0, top: 4.0, right: 8.0, bottom: 2.0),
                              child: SizedBox(
                                  height: 78,
                                  width: double.infinity,
                                  // Sélection de la date
                                  child: Card(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                      side: BorderSide(
                                        color: Config.colors.couleurSecondaireA,
                                      ),
                                    ),
                                    child: FormField<DateTime?>(
                                      validator: (value) {
                                        if (value == null) {
                                          return 'Date non sélectionnée';
                                        }
                                        return null;
                                      },
                                      builder:
                                          (FormFieldState<DateTime?> state) {
                                        return Column(
                                          children: [
                                            GestureDetector(
                                              onTap: () async {
                                                DateTime? selectedDate =
                                                    await _selectionDate(
                                                        context);
                                                if (selectedDate != null) {
                                                  setState(() {
                                                    _dateSelectionnee =
                                                        selectedDate;
                                                    state.didChange(
                                                        selectedDate); // Notifie le changement
                                                  });
                                                }
                                              },
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceAround,
                                                children: [
                                                  TextButton(
                                                    onPressed: () async {
                                                      DateTime? selectedDate =
                                                          await _selectionDate(
                                                              context);
                                                      if (selectedDate !=
                                                          null) {
                                                        setState(() {
                                                          _dateSelectionnee =
                                                              selectedDate;
                                                          state.didChange(
                                                              selectedDate); // Notifie le changement
                                                        });
                                                      }
                                                    },
                                                    child: _dateSelectionnee ==
                                                            null
                                                        ? Text(
                                                            'Sélectionner la date',
                                                            style: TextStyle(
                                                              fontSize: 14,
                                                              color: Config
                                                                  .colors
                                                                  .couleurSecondaireA,
                                                            ),
                                                          )
                                                        : Text(
                                                            '${DateFormat('EEEE d MMMM y', 'fr_FR').format(_dateSelectionnee!)}',
                                                            style: TextStyle(
                                                              color:
                                                                  Colors.black,
                                                            ),
                                                          ),
                                                  ),
                                                  Icon(
                                                    Icons
                                                        .calendar_month_outlined, // Icône de calendrier
                                                    color: Config.colors
                                                        .couleurSecondaireA,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (state.hasError)
                                              Text(
                                                state.errorText ?? '',
                                                style: TextStyle(
                                                  color: Colors.red,
                                                ),
                                              ),
                                          ],
                                        );
                                      },
                                    ),
                                  )),
                            ), */
                            // HEURE
                            Padding(
                              padding: const EdgeInsets.only(
                                  left: 8.0, top: 4.0, right: 8.0, bottom: 2.0),
                              child: SizedBox(
                                height: 78,
                                width: double.infinity,
                                // Sélection de l'heure
                                child: Card(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                    side: BorderSide(
                                      color: Config.colors.couleurSecondaireA,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceAround,
                                    children: [
                                      FormField<String>(
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return 'Heure non sélectionnée';
                                          }
                                          return null;
                                        },
                                        builder:
                                            (FormFieldState<String> state) {
                                          return Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              DropdownButton<String>(
                                                hint: Text(
                                                  'Heure de départ',
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    color: Config.colors
                                                        .couleurSecondaireA,
                                                  ),
                                                ),
                                                iconSize: 26,
                                                value: heureSelectionne,
                                                iconEnabledColor: Config
                                                    .colors.couleurSecondaireA,
                                                onChanged: (String? _heure) {
                                                  setState(() {
                                                    heureSelectionne = _heure;
                                                    state.didChange(
                                                        _heure); // Notifie le changement
                                                  });
                                                },
                                                items: listeHeures.map<
                                                        DropdownMenuItem<
                                                            String>>(
                                                    (String value) {
                                                  return DropdownMenuItem<
                                                      String>(
                                                    value: value,
                                                    child: Text(value),
                                                  );
                                                }).toList(),
                                              ),
                                              if (state.hasError)
                                                Text(
                                                  state.errorText ?? '',
                                                  style: TextStyle(
                                                      color: Colors.red),
                                                ),
                                            ],
                                          );
                                        },
                                      ),
                                      Icon(
                                          color:
                                              Config.colors.couleurSecondaireA,
                                          Icons.access_time),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            // BOUTON
                            Padding(
                              padding:
                                  const EdgeInsets.only(top: 12, bottom: 12),
                              child: ElevatedButton(
                                onPressed: () {
                                  // Vérification de la validité du formulaire
                                  if (_formKey.currentState!.validate()) {
                                    _afficherConfirmation();
                                  } else {}
                                },
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                    side: BorderSide(
                                      color: Config.colors.couleurSecondaireA,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  "Choisir une place",
                                  style: TextStyle(
                                    color: Config.colors.couleurPrimaireA,
                                    fontFamily: 'Lora',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            // ZONE D'AFFICHAGE
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                      color: Config.colors.couleurSecondaireA),
                                ),
                                child: Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: Row(
                                        children: [
                                          Text(
                                            "Départ : ",
                                            style: TextStyle(
                                                fontFamily: 'Lora',
                                                color: const Color.fromARGB(
                                                    213, 158, 158, 158),
                                                fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            '${departSelectionne?.isEmpty ?? true ? '' : departSelectionne}',
                                            style: TextStyle(
                                              fontFamily: 'Lora',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: Row(
                                        children: [
                                          Text(
                                            "Destination : ",
                                            style: TextStyle(
                                                fontFamily: 'Lora',
                                                color: const Color.fromARGB(
                                                    213, 158, 158, 158),
                                                fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            '${destinationSelectionnee?.isEmpty ?? true ? '' : destinationSelectionnee}',
                                            style: TextStyle(
                                              fontFamily: 'Lora',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: Row(
                                        children: [
                                          Text(
                                            "Date de départ : ",
                                            style: TextStyle(
                                                fontFamily: 'Lora',
                                                color: const Color.fromARGB(
                                                    213, 158, 158, 158),
                                                fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            '${_dateSelectionnee == null ? '' : DateFormat('EEEE d MMMM y', 'fr_FR').format(_dateSelectionnee!)}',
                                            style: TextStyle(
                                              fontFamily: 'Lora',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(8),
                                      child: Row(
                                        children: [
                                          Text(
                                            "Heure de départ : ",
                                            style: TextStyle(
                                                fontFamily: 'Lora',
                                                color: const Color.fromARGB(
                                                    213, 158, 158, 158),
                                                fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            '${heureSelectionne?.isEmpty ?? true ? '' : heureSelectionne}',
                                            style: TextStyle(
                                              fontFamily: 'Lora',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            Spacer(
                              flex: 1,
                            ),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
        backgroundColor: Config.colors.couleurPrimaireA,
        label: Row(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: GestureDetector(
                onTap: () {},
                child: Icon(
                    color: Config.colors.couleurSecondaireA,
                    Icons.home_outlined),
              ),
            ),
            const SizedBox(
              height: 20,
              child: VerticalDivider(
                color: Colors.white60,
                thickness: 2,
                width: 10,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: GestureDetector(
                onTap: () {},
                child: Icon(
                    color: Config.colors.couleurSecondaireA,
                    Icons.receipt_outlined),
              ),
            ),
            const SizedBox(
              height: 20,
              child: VerticalDivider(
                color: Colors.white60,
                thickness: 2,
                width: 10,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: GestureDetector(
                onTap: () {},
                child: Icon(
                    color: Config.colors.couleurSecondaireA,
                    Icons.info_outline),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  void _afficherConfirmation() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            "Confirmez votre trajet",
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Config.colors.couleurPrimaireA,
                fontWeight: FontWeight.bold,
                fontSize: 20),
          ),
          content: Text(
              "Départ : ${departSelectionne}\nDestination : ${destinationSelectionnee}\nTarif : ${4000} f"),
          actions: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: Text(
                    "Annuler",
                    style: TextStyle(color: Config.colors.couleurSecondaireA),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: Text(
                    "OK",
                    style: TextStyle(color: Config.colors.couleurSecondaireA),
                  ),
                ),
              ],
            )
          ],
        );
      },
    );
  }
}
