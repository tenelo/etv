import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:convex_bottom_bar/convex_bottom_bar.dart';
import 'package:etv/authentification/connection.dart';
import 'package:etv/bloc/bloc.dart';
import 'package:etv/bloc/event.dart';
import 'package:etv/config/config.dart';
import 'package:etv/models/models.dart';
import 'package:etv/screens/choixPlace.dart';
import 'package:etv/screens/infos.dart';
import 'package:etv/screens/mestickets.dart';
import 'package:etv/screens/petitsEcrans/choixPlace2.dart';
import 'package:etv/screens/tableauDesTickets.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:text_scroll/text_scroll.dart';

DateTime? dateActuelle = DateTime.now();
DateTime? aujourdhui =
    DateTime.utc(dateActuelle!.year, dateActuelle!.month, dateActuelle!.day);
DateTime? dateDemain = DateTime.utc(
    dateActuelle!.year, dateActuelle!.month, dateActuelle!.day + 1);
DateTime? dateApresDemain = DateTime.utc(
    dateActuelle!.year, dateActuelle!.month, dateActuelle!.day + 2);
String? dateFormatee, idMois, idMoisAnnee, idAnnee;
User? user = FirebaseAuth.instance.currentUser;

class Home2 extends StatefulWidget {
  const Home2({super.key, required this.tailleEcran});
  final int tailleEcran;

  @override
  State<Home2> createState() => _Home2State();
}

class _Home2State extends State<Home2> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();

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
  DateTime? _dateSelectionnee;
  TimeOfDay? heureSelectionnee;
  Map<String, dynamic>? userData;
  int? prix;
  bool _isLoading = false;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    // Initialisez la liste des destinations en fonction de la liste des départs
    _mettreAJourDestinations();
  }

  Future<Map<String, dynamic>?> InformationsUtilisateur() async {
    final user = FirebaseAuth.instance.currentUser;

    // Vérifier si l'utilisateur est null
    if (user == null) {
      return null; // Arrêter l'exécution si l'utilisateur est null
    }

    try {
      // Récupérer le document de l'utilisateur depuis Firestore
      DocumentSnapshot documentSnapshot = await FirebaseFirestore.instance
          .collection('utilisateurs')
          .doc(user!.uid)
          .get();

      // Vérifier si le document existe
      if (!documentSnapshot.exists) {
        return null; // Arrêter l'exécution si le document n'existe pas
      }

      // Extraire les informations du document
      Map<String, dynamic> userData =
          documentSnapshot.data() as Map<String, dynamic>;
      int points = userData['points'] ?? 0;

      // Vérifier si les points de l'utilisateur sont égaux à 0
      if (points == 0) {
        // Afficher une alerte et retourner null
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.warning,
                    color: Colors.orange,
                  ),
                  SizedBox(width: 8), // Espacement entre l'icône et le texte
                  Text(
                    'Alerte',
                    style: TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: Text(
                'Votre profil est soumis à une restriction, \nveuillez contacter l\'administrateur MVST Mobile.',
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Ferme l'alerte
                  },
                  child: Text(
                    'OK',
                    style: TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );

        return null; // Arrêter l'exécution si les points sont à 0
      }

      // Retourner les informations utilisateur
      return {
        'nom': userData['nom'] ?? '',
        'prenoms': userData['prenoms'] ?? '',
        'telephone': userData['telephone'] ?? '',
      };
    } catch (e) {
      return null; // Arrêter l'exécution en cas d'erreur
    }
  }

  Future<List<Map<String, dynamic>>> getPrixDesTickets() async {
    // Établir la connexion
    final conn = await Connexion.connexionDB();

    // Exécuter la requête
    final results = await conn.query('SELECT axe, prix FROM PrixDesTickets');

    // Transformer les résultats en une liste de maps
    final List<Map<String, dynamic>> data = results.map((_prix) {
      return {'axe': _prix['axe'], 'prix': _prix['prix']};
    }).toList();

    // Fermer la connexion
    await conn.close();

    return data;
  }

  Future<void> recuperationAffectationPrix() async {
    List<Map<String, dynamic>> data = await getPrixDesTickets();
    setState(() {
      for (var item in data) {
        prixDesBillets[item['axe']] = item['prix'];
      }
    });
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
          dateFormatee =
              DateFormat('EEEE_d_MMMM_y', 'fr_FR').format(choixDeDate);
          idMois = DateFormat('MMMM', 'fr_FR').format(choixDeDate);
          idMoisAnnee = DateFormat('MMMM_y', 'fr_FR').format(choixDeDate);
          idAnnee = DateFormat('y', 'fr_FR').format(choixDeDate);
        });
      }
      return choixDeDate;
    } catch (error) {
      return null;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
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
                    decoration: BoxDecoration(),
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
      body: TabBarView(
        controller: _tabController,
        children: [
          SafeArea(
            child: Stack(
              children: [
                Container(
                  color: Config.colors.couleurPrimaireA,
                  width: MediaQuery.of(context).size.width,
                  height: MediaQuery.of(context).size.height * 0.25,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16.0),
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
                    height: MediaQuery.of(context).size.height * 0.70,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(30),
                        topRight: Radius.circular(30),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(
                          left: 4, top: 20.0, right: 4, bottom: 20),
                      child: SingleChildScrollView(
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
                                      padding: const EdgeInsets.all(2),
                                      child: SizedBox(
                                        height: 78,
                                        width: double.infinity,
                                        child: Card(
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            side: BorderSide(
                                              color: Config
                                                  .colors.couleurSecondaireA,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceAround,
                                            children: [
                                              // FormField pour DropdownButton de départ
                                              FormField<String>(
                                                validator: (value) {
                                                  if (value == null ||
                                                      value.isEmpty) {
                                                    return 'Départ invalide';
                                                  }
                                                  return null;
                                                },
                                                builder: (FormFieldState<String>
                                                    state) {
                                                  return Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      DropdownButton<String>(
                                                        hint: Text(
                                                          ' Sélectionner Depart',
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            color: Config.colors
                                                                .couleurSecondaireA,
                                                          ),
                                                        ),
                                                        iconSize: 26,
                                                        value:
                                                            departSelectionne,
                                                        iconEnabledColor: Config
                                                            .colors
                                                            .couleurSecondaireA,
                                                        onChanged:
                                                            (String? _depart) {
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
                                                                String>>((String
                                                            value) {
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
                                                              color:
                                                                  Colors.red),
                                                        ),
                                                    ],
                                                  );
                                                },
                                              ),
                                              Icon(
                                                color: Config
                                                    .colors.couleurSecondaireA,
                                                Icons.airport_shuttle_sharp,
                                                size: 22,
                                              ),
                                              // FormField pour DropdownButton de destination
                                              FormField<String>(
                                                validator: (value) {
                                                  if (value == null ||
                                                      value.isEmpty) {
                                                    return 'Destination invalide';
                                                  }
                                                  return null;
                                                },
                                                builder: (FormFieldState<String>
                                                    state) {
                                                  return Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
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
                                                        value:
                                                            destinationSelectionnee,
                                                        iconEnabledColor: Config
                                                            .colors
                                                            .couleurSecondaireA,
                                                        onChanged: departSelectionne ==
                                                                null
                                                            ? null // Désactive le DropdownButton si aucun départ sélectionné
                                                            : (String?
                                                                _destination) {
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
                                                                String>>((String
                                                            value) {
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
                                                              color:
                                                                  Colors.red),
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
                                      padding: const EdgeInsets.all(2),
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
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              side: BorderSide(
                                                color: Config
                                                    .colors.couleurSecondaireA,
                                              ),
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10.0),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Text(
                                                        _dateSelectionnee ==
                                                                null
                                                            ? 'Sélectionner la date '
                                                            : DateFormat(
                                                                    'EEEE d MMMM y',
                                                                    'fr_FR')
                                                                .format(
                                                                    _dateSelectionnee!),
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          color: _dateSelectionnee ==
                                                                  null
                                                              ? Config.colors
                                                                  .couleurSecondaireA
                                                              : Colors.black,
                                                        ),
                                                      ),
                                                      Icon(
                                                        size: 26,
                                                        Icons
                                                            .arrow_drop_down_outlined,
                                                        color: Config.colors
                                                            .couleurSecondaireA,
                                                      ),
                                                    ],
                                                  ),
                                                  Icon(
                                                    Icons
                                                        .calendar_month_outlined,
                                                    color: Config.colors
                                                        .couleurSecondaireA,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    // HEURE
                                    Padding(
                                      padding: const EdgeInsets.all(2),
                                      child: SizedBox(
                                        height: 78,
                                        width: double.infinity,
                                        child: GestureDetector(
                                          onTap: () {
                                            _showHeureDeDepart(context);
                                          },
                                          child: Card(
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              side: BorderSide(
                                                color: Config
                                                    .colors.couleurSecondaireA,
                                              ),
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.all(10.0),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Text(
                                                        heureSelectionne ??
                                                            'Heure de départ ',
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          color: Config.colors
                                                              .couleurSecondaireA,
                                                        ),
                                                      ),
                                                      Icon(
                                                        size: 26,
                                                        Icons
                                                            .arrow_drop_down_outlined,
                                                        color: Config.colors
                                                            .couleurSecondaireA,
                                                      ),
                                                    ],
                                                  ),
                                                  Icon(
                                                    Icons.access_time,
                                                    color: Config.colors
                                                        .couleurSecondaireA,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    // BOUTON
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 12),
                                          child: ElevatedButton(
                                            onPressed: _isLoading
                                                ? null // Désactive le bouton pendant le chargement
                                                : () async {
                                                    // Vérification de la validité du formulaire
                                                    if (_formKey.currentState!
                                                        .validate()) {
                                                      setState(() {
                                                        _isLoading = true;
                                                      });

                                                      try {
                                                        // Vérifie si l'utilisateur est connecté
                                                        final _user =
                                                            await FirebaseAuth
                                                                .instance
                                                                .currentUser;
                                                        if (_user != null) {
                                                          setState(() {
                                                            user = _user;
                                                          });

                                                          // Récupère les informations utilisateur
                                                          Map<String, dynamic>?
                                                              data =
                                                              await InformationsUtilisateur();
                                                          if (data == null) {
                                                            return; // Arrêter ici si les données utilisateur ne sont pas valides
                                                          }

                                                          setState(() {
                                                            userData = data;
                                                            _nomController
                                                                    .text =
                                                                "${userData!['nom']} ${userData!['prenoms']}";
                                                            _contactController
                                                                    .text =
                                                                userData![
                                                                    'telephone'];
                                                          });

                                                          // Récupérer et affecter les prix des billets
                                                          await recuperationAffectationPrix();

                                                          String cle =
                                                              "$departSelectionne $destinationSelectionnee";

                                                          // Vérifie le prix pour la clé sélectionnée
                                                          if (prixDesBillets
                                                              .containsKey(
                                                                  cle)) {
                                                            prix =
                                                                prixDesBillets[
                                                                    cle];

                                                            // Affiche la confirmation
                                                            _afficherConfirmation();
                                                          } else {
                                                            // Affiche une erreur si le prix n'est pas trouvé
                                                            throw Exception(
                                                                'Reprenez le processus');
                                                          }
                                                        } else {
                                                          // Redirige vers la page de connexion si non connecté
                                                          Navigator.push(
                                                            context,
                                                            MaterialPageRoute(
                                                                builder:
                                                                    (context) =>
                                                                        const Login()),
                                                          );
                                                        }
                                                      } catch (e) {
                                                        // Gère les erreurs
                                                        ScaffoldMessenger.of(
                                                                context)
                                                            .showSnackBar(
                                                          SnackBar(
                                                            content: Text(
                                                                'L\'axe sélectionné n\'est pas configuré'),
                                                          ),
                                                        );
                                                      } finally {
                                                        // Désactive l'indicateur de chargement
                                                        setState(() {
                                                          _isLoading = false;
                                                        });
                                                      }
                                                    }
                                                  },
                                            style: ElevatedButton.styleFrom(
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                side: BorderSide(
                                                    color: Config.colors
                                                        .couleurSecondaireA),
                                              ),
                                            ),
                                            child: _isLoading
                                                ? SizedBox(
                                                    child:
                                                        CircularProgressIndicator(
                                                      color: Config.colors
                                                          .couleurSecondaireA,
                                                      strokeWidth: 3,
                                                    ),
                                                  )
                                                : Text(
                                                    "Choisir une place",
                                                    style: TextStyle(
                                                      color: Config.colors
                                                          .couleurPrimaireA,
                                                      fontFamily: 'Lora',
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.refresh_sharp),
                                          iconSize: 30,
                                          color:
                                              Config.colors.couleurSecondaireA,
                                          onPressed: () {
                                            // Rafraîchir la page en recréant l'état actuel
                                            Navigator.pushReplacement(
                                              context,
                                              MaterialPageRoute(
                                                  builder: (context) => Home2(
                                                        tailleEcran:
                                                            widget.tailleEcran,
                                                      )),
                                            );
                                          },
                                        ),
                                      ],
                                    ),

                                    // ZONE D'AFFICHAGE
                                    Padding(
                                      padding: const EdgeInsets.all(4.0),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                              color: Config
                                                  .colors.couleurSecondaireA),
                                        ),
                                        child: Column(
                                          children: [
                                            Padding(
                                              padding:
                                                  const EdgeInsets.all(8.0),
                                              child: Row(
                                                children: [
                                                  Text(
                                                    "Départ : ",
                                                    style: TextStyle(
                                                        fontFamily: 'Lora',
                                                        color: const Color
                                                            .fromARGB(
                                                            213, 158, 158, 158),
                                                        fontWeight:
                                                            FontWeight.bold),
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
                                              padding:
                                                  const EdgeInsets.all(8.0),
                                              child: Row(
                                                children: [
                                                  Text(
                                                    "Destination : ",
                                                    style: TextStyle(
                                                        fontFamily: 'Lora',
                                                        color: const Color
                                                            .fromARGB(
                                                            213, 158, 158, 158),
                                                        fontWeight:
                                                            FontWeight.bold),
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
                                              padding:
                                                  const EdgeInsets.all(8.0),
                                              child: Row(
                                                children: [
                                                  Text(
                                                    "Date de départ : ",
                                                    style: TextStyle(
                                                        fontFamily: 'Lora',
                                                        color: const Color
                                                            .fromARGB(
                                                            213, 158, 158, 158),
                                                        fontWeight:
                                                            FontWeight.bold),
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
                                                        color: const Color
                                                            .fromARGB(
                                                            213, 158, 158, 158),
                                                        fontWeight:
                                                            FontWeight.bold),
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
                                  ],
                                ),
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
          ),
          user != null
              ? MesTickets(
                  idUtilisateur: user!.uid,
                )
              : const Login(),
          user != null
              ? TableauDeTickets(
                  idUtilisateur: user!.uid,
                )
              : const Login(),
          Informations(),
        ],
      ),
      bottomNavigationBar: ConvexAppBar(
        color: Config.colors.couleurSecondaireA,
        backgroundColor: Config.colors.couleurPrimaireA,
        style: TabStyle.reactCircle,
        controller: _tabController,
        items: const [
          TabItem(icon: Icons.home_outlined, title: 'Accueil'),
          TabItem(icon: Icons.receipt_outlined, title: 'Tickets'),
          TabItem(icon: Icons.list, title: 'Mes Tickets'),
          TabItem(icon: Icons.info_outlined, title: 'Infos'),
        ],
      ),
    );
  }

  void _showHeureDeDepart(BuildContext context) async {
    // Récupérer les dimensions de l'écran
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final Size screenSize = overlay.size;

    // Calculer les positions centrales
    double centerX = screenSize.width / 2;
    double centerY = screenSize.height / 2;

    final selectedHour = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        centerX - 100, // Décaler légèrement vers la gauche pour centrer
        centerY - 100, // Décaler légèrement vers le haut pour centrer
        centerX + 100, // Décaler légèrement vers la droite
        centerY + 100, // Décaler légèrement vers le bas
      ),
      items: listeHeures.map((String hour) {
        return PopupMenuItem<String>(
          value: hour,
          child: Text(hour),
        );
      }).toList(),
    );

    if (selectedHour != null) {
      setState(() {
        heureSelectionne = selectedHour;
      });
    }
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
              fontSize: 18,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Départ
                Row(
                  children: [
                    Text(
                      "Départ : ",
                      style: TextStyle(
                          fontFamily: 'Lora',
                          color: const Color.fromARGB(213, 158, 158, 158),
                          fontSize: 14,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      "${departSelectionne ?? 'Non spécifié'}",
                      style: TextStyle(
                        fontFamily: 'Lora',
                      ),
                    )
                  ],
                ),
                SizedBox(height: 8),
                // Destination
                Row(
                  children: [
                    Text(
                      "Destination : ",
                      style: TextStyle(
                          fontFamily: 'Lora',
                          color: const Color.fromARGB(213, 158, 158, 158),
                          fontSize: 14,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      "${destinationSelectionnee ?? 'Non spécifiée'}",
                      style: TextStyle(
                        fontFamily: 'Lora',
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                // Tarif
                Row(
                  children: [
                    Text(
                      "Tarif : ",
                      style: TextStyle(
                          fontFamily: 'Lora',
                          color: const Color.fromARGB(213, 158, 158, 158),
                          fontSize: 14,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      "$prix f",
                      style: TextStyle(
                        fontFamily: 'Lora',
                      ),
                    )
                  ],
                ),
                SizedBox(height: 8),
                // Date de départ
                Row(
                  children: [
                    Text(
                      "Date de départ : ",
                      style: TextStyle(
                          fontFamily: 'Lora',
                          color: const Color.fromARGB(213, 158, 158, 158),
                          fontSize: 14,
                          fontWeight: FontWeight.bold),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Text(
                          "${_dateController.text}",
                          style: TextStyle(
                            fontFamily: 'Lora',
                          ),
                        ),
                      ),
                    )
                  ],
                ),
                SizedBox(height: 8),
                // Heure de départ
                Row(
                  children: [
                    Text(
                      "Heure de départ : ",
                      style: TextStyle(
                          fontFamily: 'Lora',
                          color: const Color.fromARGB(213, 158, 158, 158),
                          fontSize: 14,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      "$heureSelectionne",
                      style: TextStyle(
                        fontFamily: 'Lora',
                      ),
                    )
                  ],
                ),

                // Passager
                Row(
                  children: [
                    Text(
                      "Passager : ",
                      style: TextStyle(
                          fontFamily: 'Lora',
                          color: const Color.fromARGB(213, 158, 158, 158),
                          fontSize: 14,
                          fontWeight: FontWeight.bold),
                    ),
                    Expanded(
                      child: _construireTextField(
                        controller: _nomController,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Veuillez entrer votre nom';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                // Téléphone
                Row(
                  children: [
                    Text(
                      "Téléphone : ",
                      style: TextStyle(
                          fontFamily: 'Lora',
                          color: const Color.fromARGB(213, 158, 158, 158),
                          fontSize: 14,
                          fontWeight: FontWeight.bold),
                    ),
                    Expanded(
                      child: _construireTextField(
                        controller: _contactController,
                        keyboardType: TextInputType.phone,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Veuillez entrer votre nom';
                          }
                          return null;
                        },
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
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: Text(
                    "Annuler",
                    style: TextStyle(color: Config.colors.couleurSecondaireA),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    if (_isLoading) return; // Empêche plusieurs clics
                    setState(() {
                      _isLoading = true;
                    });
                    // Réinitialiser les tickets à 0
                    context.read<BlocCompteur>().add(EventInitialise());
                    if (widget.tailleEcran >= 6) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChoixPlaces(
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
                          ),
                        ),
                      );
                    } else {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChoixPlaces2(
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
                          ),
                        ),
                      );
                    }

                    setState(() {
                      _isLoading = false;
                    });
                  },
                  child: Text(
                    "OK",
                    style: TextStyle(color: Config.colors.couleurSecondaireA),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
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
    } else {}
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
}

void deconnexion(BuildContext context) async {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  await _auth.signOut();
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (BuildContext context) => const Login()),
    (route) => false,
  );
}

void showIncompleteFieldsSnackBar(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      duration: Duration(seconds: 8),
      backgroundColor: Color.fromARGB(255, 241, 94, 94),
      content: Text(
        'Vous n\'êtes pas authentifié, allez dans Paramètres puis Profil pour créer votre compte',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    ),
  );
}

TextFormField _construireTextField({
  required TextEditingController controller,
  TextInputType keyboardType = TextInputType.text,
  required String? Function(String?) validator,
}) {
  return TextFormField(
    style: const TextStyle(
      fontFamily: 'Lora',
      fontSize: 14,
    ),
    controller: controller,
    keyboardType: keyboardType,
    decoration: InputDecoration(
      labelStyle: TextStyle(
        fontWeight: FontWeight.bold,
        color: Config.colors.bleuFonce,
      ),
      enabledBorder: UnderlineInputBorder(),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(
          color: Config.colors
              .couleurSecondaireA, // Couleur de la ligne lorsque le champ est sélectionné
        ),
      ),
      border: UnderlineInputBorder(
        borderSide: BorderSide(
          color: Config.colors.bleuFonce,
        ),
      ),
    ),
    validator: validator,
  );
}
