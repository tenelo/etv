import 'package:etv/bloc/bloc.dart';
import 'package:etv/bloc/event.dart';
import 'package:etv/config/config.dart';
import 'package:etv/config/responsive.dart';
import 'package:etv/models/mesfonctions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ChoixPaiement2 extends StatefulWidget {
  const ChoixPaiement2({
    super.key,
    required this.idDate,
    required this.nombreDeTicket,
    required this.prixUnitaire,
    required this.id,
    required this.place,
    required this.nom,
    required this.contact,
    required this.date,
    required this.datePourCalcule,
    required this.mois,
    required this.moisAnnee,
    required this.annee,
    required this.heure,
    required this.destination,
    required this.depart,
  });
  final String idDate;
  final int nombreDeTicket;
  final int prixUnitaire;
  final String id;
  final List<int> place;
  final String nom;
  final String contact;
  final String date;
  final DateTime datePourCalcule;
  final String heure;
  final String destination;
  final String depart;
  final String mois;
  final String moisAnnee;
  final String annee;
  @override
  State<ChoixPaiement2> createState() => _ChoixPaiement2State();
}

class _ChoixPaiement2State extends State<ChoixPaiement2> {
  bool _isLoading = false;
  bool _isNavigating = false;
  @override
  void dispose() {
    if (!_isNavigating) {
      _netoyageEnCasDeFermeture();
    }
    super.dispose();
  }

  Future<void> _ajouterTicketsMySQL() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    final String documentId =
        "${widget.depart}-${widget.destination}_${widget.idDate}_${widget.heure}_h";

    try {
      final payload = {
        'documentId': documentId,
        'idUtilisateur': widget.id,
        'nom': widget.nom,
        'telephone': widget.contact,
        'date': widget.date,
        'heure': widget.heure,
        'depart': widget.depart,
        'destination': widget.destination,
        'prixDuTicket': widget.prixUnitaire,
        'places': widget.place,
        'datePourCalcule': widget.datePourCalcule.toIso8601String(),
      };

      final response = await Connexion.appelHTTP(
        'ajouterTickets.php',
        body: payload,
      );

      if (response['success'] == true) {
        listeDeVerification.clear();
        messageEnCasDeSucces(context);
      } else {
        throw Exception(response['message'] ?? 'Erreur inconnue');
      }
    } catch (error) {
      messageEnCasDecheque(context);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void messageEnCasDeSucces(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: Duration(seconds: 2), // Durée du SnackBar
        backgroundColor: Config.colors.couleurSecondaireA,
        content: Text(
          'Le paiement a été effectué avec succès',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  void messageEnCasDecheque(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: Duration(seconds: 2), // Durée du SnackBar
        backgroundColor: Color.fromARGB(255, 249, 54, 6),
        content: const Text(
          'Le paiement n\'a pas pu être effectué',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final BlocCompteur initialiseBloc = BlocProvider.of<BlocCompteur>(context);
    final r = Responsive.ofContext(context);
    return WillPopScope(
      onWillPop: () async {
        if (!_isNavigating) {
          // Si l'utilisateur revient en arrière, lancer la fonction de nettoyage
          await _netoyageEnCasDeFermeture();
        }
        return true;
      },
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            child: Container(
              color: const Color.fromARGB(199, 252, 246, 229),
              constraints: BoxConstraints(minHeight: r.height),
              width: r.width,
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 35,
                  top: 22,
                  right: 35,
                  bottom: 22,
                ),
                child: Card(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Image carte de paiement
                      Padding(
                        padding: const EdgeInsets.only(top: 14.0),
                        child: SizedBox(
                          height: r.h(0.22),
                          width: double.infinity,
                          child: Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(r.r(15)),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Container(
                              height: double.infinity,
                              width: double.infinity,
                              decoration: const BoxDecoration(
                                image: DecorationImage(
                                  image: AssetImage('assets/images/credAA.png'),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      //Boite des informations
                      SizedBox(
                        width: double.infinity,
                        height: r.r(68, min: 56, max: 80),
                        child: Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(r.r(1)),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(8.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      "2% un ticket de 8.000 coûtera 8.160",
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Text(
                                      "2.5% un ticket de 8.000 coûtera 8.200",
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Choix des paiements
                      SizedBox(
                        width: double.infinity,
                        child: Card(
                          color: Colors.white70,
                          child: Column(
                            children: [
                              //WAVE
                              GestureDetector(
                                child: Card(
                                  shadowColor: Colors.lightBlueAccent,
                                  elevation: 4,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Card(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            r.r(8),
                                          ),
                                          child: Image.asset(
                                            'assets/images/wave.png',
                                            width: r.r(70, min: 58, max: 82),
                                            height: r.r(60, min: 50, max: 70),
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      const Padding(
                                        padding: EdgeInsets.all(8.0),
                                        child: Text(
                                          "frais 2%",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                onTap: () async {
                                  var prixAvecPorcentage =
                                      widget.prixUnitaire +
                                      (widget.prixUnitaire * (2 / 100)).toInt();
                                  showDialog(
                                    context: context,
                                    builder: (BuildContext context) {
                                      return AlertDialog(
                                        title: const Text('Paiement par WAVE'),
                                        content: Text(
                                          'Vous avez commandé ${widget.nombreDeTicket} ticket(s)\nmontant total à payer : ${prixAvecPorcentage * widget.nombreDeTicket} fcfa',
                                        ),
                                        actions: <Widget>[
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              TextButton(
                                                onPressed: () {
                                                  Navigator.popUntil(
                                                    context,
                                                    (route) => route.isFirst,
                                                  );
                                                },
                                                child: const Text('Annuler'),
                                              ),
                                              TextButton(
                                                onPressed: () async {
                                                  await _ajouterTicketsMySQL();
                                                  initialiseBloc.add(
                                                    EventInitialise(),
                                                  );
                                                  Navigator.popUntil(
                                                    context,
                                                    (route) => route.isFirst,
                                                  );
                                                },
                                                child: const Text('Valider'),
                                              ),
                                            ],
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                              ),
                              //MTN
                              GestureDetector(
                                child: Card(
                                  shadowColor: Colors.yellowAccent,
                                  elevation: 4,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Card(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            r.r(8),
                                          ),
                                          child: Image.asset(
                                            'assets/images/mtn.png',
                                            width: r.r(70, min: 58, max: 82),
                                            height: r.r(60, min: 50, max: 70),
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      const Padding(
                                        padding: EdgeInsets.all(8.0),
                                        child: Text(
                                          "frais 2.5%",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                onTap: () async {
                                  var prixAvecPorcentage =
                                      widget.prixUnitaire +
                                      (widget.prixUnitaire * (2.5 / 100))
                                          .toInt();
                                  showDialog(
                                    context: context,
                                    builder: (BuildContext context) {
                                      return AlertDialog(
                                        title: const Text('Paiement par MTN'),
                                        content: Text(
                                          'Vous avez commandé ${widget.nombreDeTicket} ticket(s)\nmontant total à payer : ${prixAvecPorcentage * widget.nombreDeTicket} fcfa',
                                        ),
                                        actions: <Widget>[
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              TextButton(
                                                onPressed: () {
                                                  Navigator.popUntil(
                                                    context,
                                                    (route) => route.isFirst,
                                                  );
                                                },
                                                child: const Text('Annuler'),
                                              ),
                                              TextButton(
                                                onPressed: () async {
                                                  await _ajouterTicketsMySQL();
                                                  initialiseBloc.add(
                                                    EventInitialise(),
                                                  );
                                                  Navigator.popUntil(
                                                    context,
                                                    (route) => route.isFirst,
                                                  );
                                                },
                                                child: const Text('Valider'),
                                              ),
                                            ],
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                              ),
                              //ORANGE
                              GestureDetector(
                                child: Card(
                                  shadowColor: Colors.deepOrangeAccent,
                                  elevation: 4,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Card(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            r.r(8),
                                          ),
                                          child: Image.asset(
                                            'assets/images/orange.png',
                                            width: r.r(70, min: 58, max: 82),
                                            height: r.r(60, min: 50, max: 70),
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      const Padding(
                                        padding: EdgeInsets.all(8.0),
                                        child: Text(
                                          "frais 2.5%",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                onTap: () async {
                                  var prixAvecPorcentage =
                                      widget.prixUnitaire +
                                      (widget.prixUnitaire * (2.5 / 100))
                                          .toInt();
                                  showDialog(
                                    context: context,
                                    builder: (BuildContext context) {
                                      return AlertDialog(
                                        title: const Text(
                                          'Paiement par Orange',
                                        ),
                                        content: Text(
                                          'Vous avez commandé ${widget.nombreDeTicket} ticket(s)\nmontant total à payer : ${prixAvecPorcentage * widget.nombreDeTicket} fcfa',
                                        ),
                                        actions: <Widget>[
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              TextButton(
                                                onPressed: () {
                                                  Navigator.popUntil(
                                                    context,
                                                    (route) => route.isFirst,
                                                  );
                                                },
                                                child: const Text('Annuler'),
                                              ),
                                              TextButton(
                                                onPressed: () async {
                                                  await _ajouterTicketsMySQL();
                                                  initialiseBloc.add(
                                                    EventInitialise(),
                                                  );
                                                  Navigator.popUntil(
                                                    context,
                                                    (route) => route.isFirst,
                                                  );
                                                },
                                                child: const Text('Valider'),
                                              ),
                                            ],
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                              ),
                              //MOOV
                              GestureDetector(
                                child: Card(
                                  shadowColor: const Color.fromARGB(
                                    255,
                                    12,
                                    92,
                                    196,
                                  ),
                                  elevation: 4,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Card(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            r.r(8),
                                          ),
                                          child: Image.asset(
                                            'assets/images/moov.png',
                                            width: r.r(70, min: 58, max: 82),
                                            height: r.r(60, min: 50, max: 70),
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      const Padding(
                                        padding: EdgeInsets.all(8.0),
                                        child: Text(
                                          "frais 2.5%",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                onTap: () async {
                                  var prixAvecPorcentage =
                                      widget.prixUnitaire +
                                      (widget.prixUnitaire * (2.5 / 100))
                                          .toInt();
                                  showDialog(
                                    context: context,
                                    builder: (BuildContext context) {
                                      return AlertDialog(
                                        title: const Text('Paiement par MooV'),
                                        content: Text(
                                          'Vous avez commandé ${widget.nombreDeTicket} ticket(s)\nmontant total à payer : ${prixAvecPorcentage * widget.nombreDeTicket} fcfa',
                                        ),
                                        actions: <Widget>[
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              TextButton(
                                                onPressed: () {
                                                  Navigator.popUntil(
                                                    context,
                                                    (route) => route.isFirst,
                                                  );
                                                },
                                                child: const Text('Annuler'),
                                              ),
                                              TextButton(
                                                onPressed: () async {
                                                  await _ajouterTicketsMySQL();
                                                  initialiseBloc.add(
                                                    EventInitialise(),
                                                  );
                                                  Navigator.popUntil(
                                                    context,
                                                    (route) => route.isFirst,
                                                  );
                                                },
                                                child: const Text('Valider'),
                                              ),
                                            ],
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_isLoading)
                        const Center(child: CircularProgressIndicator()),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> _netoyageEnCasDeFermeture() async {
    if (listeDeVerification.isNotEmpty) {
      await supprimerPlaces(
        widget.depart,
        widget.destination,
        widget.idDate,
        widget.id,
        widget.mois,
        widget.moisAnnee,
        widget.annee,
        widget.heure,
        listeDeVerification,
      );
    }
    listeDeVerification.clear();
    return true;
  }
}
