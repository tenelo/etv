// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'package:etv/mes_services/mesFonctions.dart';
import 'package:etv/services/compte_a_rebours.dart';
import 'package:socket_io_client_new/socket_io_client_new.dart' as io;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:etv/bloc/bloc.dart';
import 'package:etv/bloc/event.dart';
import 'package:etv/bloc/state.dart';
import 'package:etv/config/config.dart';
import 'package:etv/mes_services/auth_service.dart';
import 'package:etv/models/models.dart';
import 'package:etv/screens/listeTicketAvantpaiement.dart';
import 'package:etv/screens/places_commun.dart';
import 'package:etv/services/api_client.dart';
import 'package:etv/services/token_storage.dart';

// ── Couleurs standard (identité ETV) ───────────────
// Libre = rouge ETV, ma place = or ETV, occupée / réservée = gris.
Color get _couleurDispo => Config.colors.authButtonDisabled;
Color get _couleurPrise => Config.colors.placeOccupee;
Color get _couleurMaPlace => Config.colors.placeOccupeeParMoi;
const Color _couleurVendu = Color.fromARGB(255, 198, 197, 197);
// Accoudoirs / dossier des sièges (rose pâle ETV).
Color get _couleurAccoudoir => Config.colors.couleurPrimaireC;
// Siège chauffeur : ton sombre neutre.
const Color _couleurChauffeur = Color(0xFF424242);

class ChoixPlaces extends StatefulWidget {
  const ChoixPlaces({
    super.key,
    required this.idDate,
    required this.id,
    required this.depart,
    required this.destination,
    required this.nom,
    required this.contact,
    required this.date,
    required this.mois,
    required this.moisAnnee,
    required this.annee,
    required this.heure,
    required this.prixDuBillet,
    required this.typeVoyage,
    this.documentId,
  });
  final String idDate;
  final String id;
  final String nom;
  final String contact;
  final String date;
  final String mois;
  final String moisAnnee;
  final String annee;
  final String heure;
  final String depart;
  final String destination;
  final int prixDuBillet;
  final String typeVoyage;
  final String? documentId;
  @override
  State<ChoixPlaces> createState() => _ChoixPlacesState();
}

class _ChoixPlacesState extends State<ChoixPlaces> {
  // documentId resolu (recu de commande.dart) ou reconstruit en repli.
  String get _documentId =>
      (widget.documentId != null && widget.documentId!.isNotEmpty)
      ? widget.documentId!
      : '${widget.depart}-${widget.destination}_${widget.idDate}_${widget.heure}_h';

  // Durée du compte à rebours de sélection. Le compte à rebours lui-même
  // est partagé avec Tickets et le récapitulatif (CompteARebours).
  static const int _dureeSelection = 90;
  bool _isLoading = true;
  late io.Socket socket;

  // ── État centralisé (remplace les globaux listeDesPlacesOccupees / listeDeVerification) ──
  final Set<int> _selectedSeats =
      {}; // confirmées par le serveur (= mes places)
  final Set<int> _loadingSeats = {}; // en attente de réponse serveur
  Set<int> _occupiedSeats = {}; // occupées par d'autres voyageurs
  Set<int> _mesPlacesAchetees = {}; // mes places déjà achetées (Tickets à moi)

  @override
  void initState() {
    super.initState();
    _chargerPlacesEtConnecterSocket();
    // Après la première image : la route de cet écran est alors connue.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _demarrerCompteARebours();
    });
  }

  @override
  void dispose() {
    if (_selectedSeats.isNotEmpty && socket.connected) {
      socket.emit('liberer_places', {
        'depart': widget.depart,
        'destination': widget.destination,
        'date': widget.idDate,
        'heure': widget.heure,
        'documentId': _documentId,
        'numerosDePlace': _selectedSeats.toList(),
      });
    }
    // Si le socket est deja deconnecte a ce stade, le serveur a deja
    // libere les places via gererDeconnexion au moment de la
    // deconnexion (voir etv-socket/handlers/places.js) — plus besoin
    // d'appel de secours ici.
    socket.off('place_prise');
    socket.off('place_liberee');
    socket.off('place_confirmee');
    socket.off('place_echec');
    socket.off('liberation_echec');
    socket.off('connect');
    socket.offAny();
    socket.disconnect();
    socket.dispose();
    // Fermeture normale de l'écran : arrête le compte à rebours partagé
    // (sans effet si c'est l'expiration qui ferme l'écran).
    CompteARebours.instance.arreterPour(this);
    super.dispose();
  }

  // Appelé uniquement à l'expiration du compte à rebours partagé
  // (CompteARebours.expirer), quel que soit l'écran affiché.
  void stopCountdown() {
    if (_selectedSeats.isNotEmpty && socket.connected) {
      socket.emit('liberer_places', {
        'depart': widget.depart,
        'destination': widget.destination,
        'date': widget.idDate,
        'heure': widget.heure,
        'documentId': _documentId,
        'numerosDePlace': _selectedSeats.toList(),
      });
    }
    socket.off('place_prise');
    socket.off('place_liberee');
    socket.off('place_confirmee');
    socket.off('place_echec');
    socket.off('liberation_echec');
    socket.offAny();
    socket.disconnect();
  }

  void _demarrerCompteARebours() {
    final route = ModalRoute.of(context);
    if (route == null) return;
    CompteARebours.instance.demarrer(
      secondes: _dureeSelection,
      proprietaire: this,
      navigateur: Navigator.of(context),
      routeChoix: route,
      surExpiration: stopCountdown,
    );
  }

  Future<void> _chargerPlacesEtConnecterSocket() async {
    await _chargerPlacesViaHttp();
    if (mounted) await _connecterSocket();
  }

  Future<void> _chargerPlacesViaHttp() async {
    try {
      final response = await ApiClient.instance.post(
        'placesAssises.php',
        body: {
          'documentId': _documentId,
          'idUtilisateur': AuthService.getUid(),
        },
        timeout: const Duration(seconds: 10),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> placesData = data['places'] ?? [];
        if (mounted) {
          setState(() {
            _mesPlacesAchetees = Set<int>.from(
              placesData
                  .where((p) => p['estAMoi'] == true)
                  .map((p) => p['place'] as int),
            );
            _occupiedSeats =
                Set<int>.from(placesData.map((p) => p['place'] as int))
                  ..removeAll(_selectedSeats)
                  ..removeAll(_mesPlacesAchetees);
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _connecterSocket() async {
    final token = await TokenStorage.getToken();
    if (!mounted) return;
    socket = io.io(
      kBaseUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .setQuery({'token': token ?? ''})
          .disableAutoConnect()
          .build(),
    );
    // CREATION DU DEPART
    void rejoindreLaRoom() {
      if (!mounted) return;
      socket.emit('rejoindre_room', {
        'depart': widget.depart,
        'destination': widget.destination,
        'date': widget.idDate,
        'heure': widget.heure,
        'documentId': _documentId,
        'mois': widget.mois,
        'moisAnnee': widget.moisAnnee,
        'annee': widget.annee,
      });
    }

    socket.onConnect((_) => rejoindreLaRoom());

    socket.onConnectError((err) {});
    socket.onError((err) {});

    socket.onReconnect((_) {
      if (!mounted) return;
      socket.emit('rejoindre_room', {
        'depart': widget.depart,
        'destination': widget.destination,
        'date': widget.idDate,
        'heure': widget.heure,
        'documentId': _documentId,
        'mois': widget.mois,
        'moisAnnee': widget.moisAnnee,
        'annee': widget.annee,
      });
      // Resynchronise l'etat complet des places : pendant la coupure,
      // d'autres clients ont pu prendre ou liberer des sieges sans que
      // ce client le sache (aucun evenement temps reel recu hors ligne).
      _chargerPlacesViaHttp();
    });

    // ── Mises à jour temps réel des autres voyageurs ──────────────────────────
    socket.on('place_prise', (data) {
      if (!mounted) return;
      final int place = data['numeroDePlace'];
      // Ne pas marquer ses propres places comme occupées par un autre
      if (_selectedSeats.contains(place) || _loadingSeats.contains(place)) {
        return;
      }
      setState(() => _occupiedSeats.add(place));
    });

    socket.on('place_liberee', (data) {
      if (!mounted) return;
      final List<dynamic> places = data['numerosDePlace'];
      setState(() {
        for (final p in places) {
          _occupiedSeats.remove(p as int);
        }
      });
    });

    // ── Réponses aux demandes de sélection de CE voyageur ────────────────────
    socket.on('place_confirmee', (data) {
      if (!mounted) return;
      final int place = data['numeroDePlace'];
      if (!_loadingSeats.contains(place)) return;
      setState(() {
        _loadingSeats.remove(place);
        _selectedSeats.add(place);
      });
      BlocProvider.of<BlocCompteur>(context).add(EventIcrement());
    });

    socket.on('place_echec', (data) {
      if (!mounted) return;
      final int place = data['numeroDePlace'];
      setState(() {
        _loadingSeats.remove(place);
        _occupiedSeats.add(place);
      });
      showAlertDialog(context);
    });

    socket.on('liberation_echec', (data) {
      if (!mounted) return;
      final places = Set<int>.from(
        (data['numerosDePlace'] ?? []).map((p) => p as int),
      );
      setState(() {
        _selectedSeats.addAll(places);
        _occupiedSeats.removeAll(places);
        _loadingSeats.removeAll(places);
      });
      showAlertDialogLiberationEchec(context);
    });

    socket.onDisconnect((_) {});

    socket.connect();
    // Filet : si le socket est deja connecte a ce stade (cas ou onConnect
    // ne se redeclenche pas), on rejoint la room explicitement. Le serveur
    // gere les rejoins multiples sans probleme.
    if (socket.connected) {
      rejoindreLaRoom();
    }
  }

  // ── Logique de sélection centralisée ─────────────────────────────────────────
  void _onSeatTap(int numero) {
    // Ignorer si occupée ou en cours de traitement
    if (_occupiedSeats.contains(numero) || _loadingSeats.contains(numero)) {
      return;
    }

    if (_selectedSeats.contains(numero)) {
      // Désélectionner : immédiat, aucune attente serveur
      setState(() => _selectedSeats.remove(numero));
      socket.emit('liberer_places', {
        'depart': widget.depart,
        'destination': widget.destination,
        'date': widget.idDate,
        'heure': widget.heure,
        'documentId': _documentId,
        'numerosDePlace': [numero],
      });
      BlocProvider.of<BlocCompteur>(context).add(EventDecrement());
    } else {
      // Sélectionner : attendre confirmation serveur avant d'incrémenter
      setState(() => _loadingSeats.add(numero));
      socket.emit('choisir_place', {
        'depart': widget.depart,
        'destination': widget.destination,
        'date': widget.idDate,
        'heure': widget.heure,
        'documentId': _documentId,
        'mois': widget.mois,
        'moisAnnee': widget.moisAnnee,
        'annee': widget.annee,
        'numeroDePlace': numero,
        'typeVoyage': widget.typeVoyage,
      });
      // Filet de sécurité : si aucune réponse serveur (place_confirmee /
      // place_echec / liberation_echec) n'arrive dans ce délai — cas d'une
      // déconnexion survenant juste après cet emit, où la réponse ne peut
      // plus jamais nous parvenir — on débloque le siège localement pour
      // qu'il redevienne tapable. En fonctionnement normal, la réponse
      // arrive bien avant ce délai et ce timer ne fait rien.
      Future.delayed(const Duration(seconds: 15), () {
        if (!mounted) return;
        if (_loadingSeats.contains(numero)) {
          setState(() => _loadingSeats.remove(numero));
        }
      });
    }
  }

  void _naviguerVersTickets(BuildContext context, int ticketCount) {
    if (_selectedSeats.isNotEmpty) {
      // Il doit rester au moins 60 s pour Tickets et le récapitulatif.
      CompteARebours.instance.garantirAuMoins(60);
      // Le socket reste connecté pendant la navigation
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Tickets(
            idDate: widget.idDate,
            nombreDeTicket: ticketCount,
            place: _selectedSeats.toList(),
            id: widget.id,
            nom: widget.nom,
            contact: widget.contact,
            date: widget.date,
            mois: widget.mois,
            moisAnnee: widget.moisAnnee,
            annee: widget.annee,
            heure: widget.heure,
            depart: widget.depart,
            destination: widget.destination,
            prixDuTicket: widget.prixDuBillet,
            typeVoyage: widget.typeVoyage,
            documentId: _documentId,
          ),
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text(''),
            content: const Text('Vous n\'avez choisi aucune place.'),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
    }
  }

  Widget _place(int numero) {
    return Places(
      key: ValueKey(numero),
      numero: numero,
      isSelected:
          _selectedSeats.contains(numero) ||
          _mesPlacesAchetees.contains(numero),
      isLoading: _loadingSeats.contains(numero),
      isOccupied: _occupiedSeats.contains(numero),
      onTap: () => _onSeatTap(numero),
    );
  }

  Widget _placeReservee(int numero) => PlacesReservees(numero: numero);

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    final largeurEcran = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: c.homeBackground,
      appBar: AppBar(
        toolbarHeight: 52,
        iconTheme: IconThemeData(color: c.homeAccent),
        title: EnTeteTrajet(
          trajet: '${widget.depart} → ${widget.destination}',
          detail: '${formaterHeure(widget.heure)} h · Standard',
        ),
        centerTitle: true,
        backgroundColor: c.authButtonDisabled,
        actions: const [PiluleTemps()],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: c.homeAccent,
                strokeWidth: 3,
              ),
            )
          : Container(
              color: c.homeBackground,
              child: Center(
                child: Column(
                  children: [
                    LegendePlaces(
                      libre: _couleurDispo,
                      maPlace: _couleurMaPlace,
                      prise: _couleurPrise,
                      reservee: _couleurVendu,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            width: petitEcran
                                ? largeurEcran * 0.82
                                : largeurEcran * 0.76,
                            child: Padding(
                              padding: const EdgeInsets.all(4.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: c.couleurPrimaireC,
                                    width: 1.5,
                                  ),
                                  borderRadius: const BorderRadius.all(
                                    Radius.circular(50),
                                  ),
                                  color: c.interieurDuCar,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Column(
                                    children: [
                                      // Rangée du fond aussi large que le bloc
                                      // 2 places + 3 places : 59 s'aligne sur la
                                      // colonne de gauche, 63 sur celle de droite.
                                      IntrinsicWidth(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                _place(59),
                                                _place(60),
                                                _place(61),
                                                _place(62),
                                                _place(63),
                                              ],
                                            ),
                                            IntrinsicHeight(
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Row(
                                                        children: [
                                                          _place(54),
                                                          _place(55),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(49),
                                                          _place(50),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(44),
                                                          _place(45),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(39),
                                                          _place(40),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(34),
                                                          _place(35),
                                                        ],
                                                      ),
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets.all(
                                                              8.0,
                                                            ),
                                                        child: porte(),
                                                      ),
                                                      const SizedBox(height: 1),
                                                      Row(
                                                        children: [
                                                          _place(29),
                                                          _place(30),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(24),
                                                          _place(25),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(19),
                                                          _place(20),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(14),
                                                          _place(15),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(9),
                                                          _place(10),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _placeReservee(4),
                                                          _placeReservee(5),
                                                        ],
                                                      ),
                                                      // Porte avant, sur la même ligne que
                                                      // le siège conducteur (bas de colonne).
                                                      const Spacer(),
                                                      SizedBox(
                                                        height:
                                                            largeurEcran *
                                                                0.092 +
                                                            6.6,
                                                        child: Padding(
                                                          padding:
                                                              const EdgeInsets.only(
                                                                left: 8.0,
                                                              ),
                                                          child: Center(
                                                            child: porte(),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  SizedBox(
                                                    width: largeurEcran * 0.09,
                                                  ),
                                                  Column(
                                                    children: [
                                                      Row(
                                                        children: [
                                                          _place(58),
                                                          _place(57),
                                                          _place(56),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(53),
                                                          _place(52),
                                                          _place(51),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(48),
                                                          _place(47),
                                                          _place(46),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(43),
                                                          _place(42),
                                                          _place(41),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(38),
                                                          _place(37),
                                                          _place(36),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(33),
                                                          _place(32),
                                                          _place(31),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(28),
                                                          _place(27),
                                                          _place(26),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(23),
                                                          _place(22),
                                                          _place(21),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(18),
                                                          _place(17),
                                                          _place(16),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(13),
                                                          _place(12),
                                                          _place(11),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _place(8),
                                                          _place(7),
                                                          _place(6),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          _placeReservee(3),
                                                          _placeReservee(2),
                                                          _placeReservee(1),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          SizedBox(
                                                            width:
                                                                largeurEcran *
                                                                0.155,
                                                          ),
                                                          PlacesChauffeur(),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          // Porte déplacée plus haut : on garde sa
                                          // place (invisible) pour ne pas décaler
                                          // le volant.
                                          Visibility(
                                            visible: false,
                                            maintainSize: true,
                                            maintainAnimation: true,
                                            maintainState: true,
                                            child: porte(),
                                          ),
                                          SizedBox(width: largeurEcran * 0.385),
                                          Column(
                                            children: [
                                              Container(
                                                height: largeurEcran * 0.10,
                                                width: largeurEcran * 0.13,
                                                decoration: const BoxDecoration(
                                                  image: DecorationImage(
                                                    image: AssetImage(
                                                      'assets/images/volant4_sf.png',
                                                    ),
                                                    fit: BoxFit.contain,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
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
              ),
            ),
      bottomNavigationBar: BlocSelector<BlocCompteur, CompteurState, int>(
        selector: (state) => state.tickets,
        builder: (context, ticketCount) => RecapSelection(
          places: (_selectedSeats.toList()..sort()),
          prixUnitaire: widget.prixDuBillet,
          couleurBouton: c.authButtonDisabled,
          couleurTexteBouton: Colors.white,
          onValider: () => _naviguerVersTickets(context, ticketCount),
        ),
      ),
    );
  }
}

// ── Place cliquable (stateless : tout l'état vient du parent) ─────────────────
class Places extends StatelessWidget {
  const Places({
    super.key,
    required this.numero,
    required this.isSelected,
    required this.isLoading,
    required this.isOccupied,
    required this.onTap,
  });
  final int numero;
  final bool isSelected;
  final bool isLoading;
  final bool isOccupied;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final Color couleurSiege = isSelected
        ? _couleurMaPlace
        : isOccupied
        ? _couleurPrise
        : _couleurDispo;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.all(petitEcran ? 0.5 : 1.0),
        padding: EdgeInsets.all(petitEcran ? 0.5 : 0.8),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (isLoading)
              CircularProgressIndicator(color: Config.colors.couleurDfond)
            else
              Card(
                color: couleurSiege,
                margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SizedBox(
                  height: w * 0.092,
                  width: w * 0.092,
                  child: Center(
                    child: Text(
                      numero.toString(),
                      style: TextStyle(
                        color: isSelected
                            ? Config.colors.homeTextPrimary
                            : Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: -3,
              child: Card(
                color: _couleurAccoudoir,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox(height: w * 0.053, width: w * 0.014),
              ),
            ),
            Positioned(
              right: -3,
              child: Card(
                color: _couleurAccoudoir,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox(height: w * 0.053, width: w * 0.014),
              ),
            ),
            Positioned(
              top: -6,
              child: Card(
                color: _couleurAccoudoir,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox(height: w * 0.016, width: w * 0.067),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void showAlertDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: const Text('Place occupée à l\'instant'),
        content: const Text(
          'La place vient d\'être prise par quelqu\'un d\'autre',
        ),
        actions: [
          TextButton(
            child: const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    },
  );
}

void showAlertDialogLiberationEchec(BuildContext context) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: const Text('Libération échouée'),
        content: const Text(
          'La désélection de la place n\'a pas pu être confirmée par le serveur. Elle reste réservée à votre nom — réessayez si besoin.',
        ),
        actions: [
          TextButton(
            child: const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    },
  );
}

// ignore: must_be_immutable
class PlacesReservees extends StatelessWidget {
  const PlacesReservees({super.key, required this.numero});
  final int numero;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return Container(
      margin: EdgeInsets.all(petitEcran ? 0.5 : 1.0),
      padding: EdgeInsets.all(petitEcran ? 0.5 : 0.8),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Card(
            color: _couleurVendu,
            margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            child: SizedBox(
              height: w * 0.092,
              width: w * 0.092,
              child: Center(
                child: Text(
                  numero.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: -3,
            child: Card(
              color: _couleurAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(height: w * 0.053, width: w * 0.014),
            ),
          ),
          Positioned(
            right: -3,
            child: Card(
              color: _couleurAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(height: w * 0.053, width: w * 0.014),
            ),
          ),
          Positioned(
            top: -6,
            child: Card(
              color: _couleurAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(height: w * 0.016, width: w * 0.067),
            ),
          ),
        ],
      ),
    );
  }
}

// ignore: must_be_immutable
class PlacesChauffeur extends StatelessWidget {
  const PlacesChauffeur({super.key});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return Container(
      margin: const EdgeInsets.all(0.5),
      padding: const EdgeInsets.all(0.8),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Card(
            color: _couleurChauffeur,
            margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            child: SizedBox(
              height: w * 0.092,
              width: w * 0.092,
              child: const Center(
                child: Text(
                  "",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: -3,
            child: Card(
              color: _couleurAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(height: w * 0.053, width: w * 0.014),
            ),
          ),
          Positioned(
            right: -3,
            child: Card(
              color: _couleurAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(height: w * 0.053, width: w * 0.014),
            ),
          ),
          Positioned(
            top: -6,
            child: Card(
              color: _couleurAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(height: w * 0.016, width: w * 0.067),
            ),
          ),
        ],
      ),
    );
  }
}
