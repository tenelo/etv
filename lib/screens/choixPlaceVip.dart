// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'package:etv/mes_services/mesFonctions.dart';
import 'package:etv/services/compte_a_rebours.dart';
import 'package:etv/screens/choixPlace.dart';
import 'package:socket_io_client_new/socket_io_client_new.dart' as io;
import 'package:badges/badges.dart' as badges;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:etv/bloc/bloc.dart';
import 'package:etv/bloc/event.dart';
import 'package:etv/bloc/state.dart';
import 'package:etv/config/app_colors.dart';
import 'package:etv/config/config.dart';
import 'package:etv/mes_services/auth_service.dart';
import 'package:etv/models/models.dart';
import 'package:etv/screens/listeTicketAvantpaiement.dart';
import 'package:etv/services/api_client.dart';
import 'package:etv/services/token_storage.dart';

// ── Couleurs VIP (identité ETV : VIP = or) ─────────
// Libre = or pâle contour or, ma place = rouge ETV plein,
// occupée / réservée = gris.
/// Agrandissement des fauteuils VIP (1.0 = taille d'origine).
/// Les fauteuils, accoudoirs, dossiers et numéros grandissent ensemble ;
/// la taille du car ne change pas.
const double _agrandissementVip = 1.10;

Color get _vipOr => Config.colors.couleurSecondaireA;
const Color _vipFond = Color.fromARGB(255, 255, 255, 255);
Color get _vipSiege => Config.colors.placeDispoVip;
Color get _vipSiegeOccupe => Config.colors.placeOccupeeVip;
const Color _vipSiegeReserve = Color.fromARGB(255, 198, 197, 197);
Color get _vipMaPlace => Config.colors.placeOccupeeParMoiVip;
// Accoudoirs / dossier des sièges VIP (or soutenu).
Color get _vipAccoudoir => Config.colors.couleurSecondaireB;
// Siège chauffeur : ton sombre neutre.
const Color _vipChauffeur = Color(0xFF424242);

class ChoixPlacesVip extends StatefulWidget {
  const ChoixPlacesVip({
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
  State<ChoixPlacesVip> createState() => _ChoixPlacesVipState();
}

class _ChoixPlacesVipState extends State<ChoixPlacesVip> {
  // documentId resolu (recu de commande.dart) ou reconstruit en repli.
  String get _documentId =>
      (widget.documentId != null && widget.documentId!.isNotEmpty)
      ? widget.documentId!
      : '${widget.depart}-${widget.destination}_${widget.idDate}_${widget.heure}_h';

  // Durée du compte à rebours de sélection. Le compte à rebours lui-même
  // est partagé avec Tickets et le récapitulatif (CompteARebours).
  static const int _dureeSelection = 150;
  bool _isLoading = true;
  late io.Socket socket;

  // ── État centralisé ───────────────────────────────────────────────────────
  final Set<int> _selectedSeats = {}; // confirmées par le serveur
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
    socket.off('places_chargees');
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
    socket.off('places_chargees');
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

    // ── Mises à jour temps réel des autres voyageurs ──────────────────────────
    socket.on('place_prise', (data) {
      if (!mounted) return;
      final int place = data['numeroDePlace'];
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
    if (_occupiedSeats.contains(numero) || _loadingSeats.contains(numero)) {
      return;
    }

    if (_selectedSeats.contains(numero)) {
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

  void _naviguerVersTickets(BuildContext context, CompteurState state) {
    if (_selectedSeats.isNotEmpty) {
      // Il doit rester au moins 60 s pour Tickets et le récapitulatif.
      CompteARebours.instance.garantirAuMoins(60);
      // Le socket reste connecté pendant la navigation
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Tickets(
            idDate: widget.idDate,
            nombreDeTicket: state.tickets,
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
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Center(
              child: Text(
                'Aucune place',
                style: TextStyle(
                  color: Config.colors.authButtonDisabled,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            content: const Text(
              'Vous n\'avez choisi aucune place.',
              style: TextStyle(color: Colors.black54),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'OK',
                  style: TextStyle(
                    color: Config.colors.authButtonDisabled,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      );
    }
  }

  Widget _rangee2(List<int> numeros) {
    return Row(
      children: numeros
          .map(
            (n) => PlacesVip(
              key: ValueKey(n),
              numero: n,
              isSelected:
                  _selectedSeats.contains(n) || _mesPlacesAchetees.contains(n),
              isLoading: _loadingSeats.contains(n),
              isOccupied: _occupiedSeats.contains(n),
              onTap: () => _onSeatTap(n),
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: _vipFond,
      appBar: AppBar(
        toolbarHeight: screenHeight * 0.07,
        iconTheme: IconThemeData(color: c.homeAccent),
        backgroundColor: c.authButtonDisabled,
        elevation: 0,
        centerTitle: true,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(kIconeVip, color: _vipOr, size: screenWidth * 0.045),
                  const SizedBox(width: 6),
                  Text(
                    "${widget.depart} → ${widget.destination}",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: screenWidth * 0.040,
                    ),
                  ),
                ],
              ),
              Text(
                "${widget.date} • ${formaterHeure(widget.heure)} h",
                style: TextStyle(
                  color: c.couleurTertiaire,
                  fontWeight: FontWeight.w500,
                  fontSize: screenWidth * 0.030,
                ),
              ),
            ],
          ),
        ),
        actions: [
          // Temps restant du compte à rebours partagé.
          ValueListenableBuilder<int>(
            valueListenable: CompteARebours.instance.secondesRestantes,
            builder: (context, secondes, _) =>
              Padding(
                padding: EdgeInsets.only(right: screenWidth * 0.02),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: secondes <= 10 ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$secondes s',
                      style: TextStyle(
                        color: secondes <= 10 ? c.authButtonDisabled : _vipOr,
                        fontWeight: FontWeight.bold,
                        fontSize: screenWidth * 0.040,
                      ),
                    ),
                  ),
                ),
              ),
          ),
          BlocBuilder<BlocCompteur, CompteurState>(
            builder: (context, state) {
              return IconButton(
                onPressed: () => _naviguerVersTickets(context, state),
                icon: badges.Badge(
                  badgeStyle: badges.BadgeStyle(badgeColor: _vipOr),
                  badgeAnimation: const badges.BadgeAnimation.fade(),
                  position: badges.BadgePosition.topEnd(top: -12, end: -10),
                  badgeContent: Text(
                    "${state.tickets}",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: c.homeTextPrimary,
                    ),
                  ),
                  child: Icon(Icons.receipt_outlined, color: _vipOr),
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _vipOr))
          : Container(
              color: c.homeBackground,
              child: Center(
                child: SingleChildScrollView(
                  child: SizedBox(
                    width: petitEcran ? screenWidth * 0.72 : screenWidth * 0.76,
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: _vipOr, width: 1.5),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(50),
                          ),
                          color: c.couleurTertiaire.withValues(alpha: 0.35),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Column(
                            children: [
                              // ── CORPS DU BUS 2+2 ─────────────────────────
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // ── RANGÉE GAUCHE ─────────────────────────
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Dernière rangée (dans la même colonne
                                      // pour être alignée sur les autres).
                                      _rangee2([50, 49]),
                                      _rangee2([41, 42]),
                                      _rangee2([37, 38]),
                                      _rangee2([33, 34]),
                                      _rangee2([29, 30]),
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 8.0,
                                          bottom: 8.0,
                                          left: 8.0,
                                        ),
                                        child: porte(),
                                      ),
                                      _rangee2([25, 26]),
                                      _rangee2([21, 22]),
                                      _rangee2([17, 18]),
                                      _rangee2([13, 14]),
                                      _rangee2([9, 10]),
                                      _rangee2([5, 6]),
                                      Row(
                                        children: [
                                          PlacesVipReservees(numero: 1),
                                          PlacesVipReservees(numero: 2),
                                        ],
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          left: 10,
                                          top: 10.0,
                                        ),
                                        child: porte(),
                                      ),
                                    ],
                                  ),

                                  // ── COULOIR ───────────────────────────────
                                  SizedBox(width: screenWidth * 0.09),

                                  // ── RANGÉE DROITE ─────────────────────────
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      // Dernière rangée.
                                      _rangee2([48, 47]),
                                      _rangee2([45, 46]),
                                      _rangee2([43, 44]),
                                      _rangee2([39, 40]),
                                      _rangee2([35, 36]),
                                      _rangee2([31, 32]),
                                      const SizedBox(height: 4),
                                      _rangee2([27, 28]),
                                      _rangee2([23, 24]),
                                      _rangee2([19, 20]),
                                      _rangee2([15, 16]),
                                      _rangee2([11, 12]),
                                      _rangee2([7, 8]),
                                      Row(
                                        children: [
                                          PlacesVipReservees(numero: 3),
                                          PlacesVipReservees(numero: 4),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          const SizedBox(width: 10),
                                          PlacesVipChauffeur(),
                                        ],
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          top: 4.0,
                                        ),
                                        child: Container(
                                          height: screenWidth * 0.10,
                                          width: screenWidth * 0.13,
                                          decoration: const BoxDecoration(
                                            image: DecorationImage(
                                              image: AssetImage(
                                                'assets/images/volant4_sf.png',
                                              ),
                                              fit: BoxFit.contain,
                                            ),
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
      floatingActionButton: BlocBuilder<BlocCompteur, CompteurState>(
        builder: (context, state) {
          return badges.Badge(
            badgeStyle: badges.BadgeStyle(
              badgeColor: c.authButtonDisabled,
              padding: const EdgeInsets.all(6),
            ),
            badgeAnimation: const badges.BadgeAnimation.fade(),
            position: badges.BadgePosition.topEnd(top: -10, end: -6),
            badgeContent: Text(
              '${state.tickets}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: _vipFond,
              ),
            ),
            child: FloatingActionButton(
              backgroundColor: _vipOr,
              onPressed: () => _naviguerVersTickets(context, state),
              child: Text(
                'Valider',
                style: TextStyle(
                  color: c.homeTextPrimary,
                  fontSize: screenWidth * 0.035,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Place VIP cliquable (stateless : tout l'état vient du parent) ─────────────
class PlacesVip extends StatelessWidget {
  const PlacesVip({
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
    final double screenWidth = MediaQuery.of(context).size.width;
    final double siegeSize = petitEcran
        ? screenWidth * 0.090 * _agrandissementVip
        : screenWidth * 0.093 * _agrandissementVip;

    final Color couleur = isSelected
        ? _vipMaPlace
        : isOccupied
        ? _vipSiegeOccupe
        : _vipSiege;

    // Numéros des sièges en blanc (libre, occupé ou choisi).
    const Color textColor = Colors.white;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.all(screenWidth * 0.003),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (isLoading)
              SizedBox(
                height: siegeSize,
                width: siegeSize,
                child: CircularProgressIndicator(color: _vipOr, strokeWidth: 2),
              )
            else
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                color: couleur,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: isOccupied ? Colors.transparent : _vipOr,
                    width: 0.5,
                  ),
                ),
                child: SizedBox(
                  height: siegeSize,
                  width: siegeSize,
                  child: Center(
                    child: Text(
                      numero.toString(),
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: screenWidth * 0.030 * _agrandissementVip,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: -screenWidth * 0.005 * _agrandissementVip,
              child: Card(
                color: _vipAccoudoir,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox(
                  height: siegeSize * 0.5,
                  width: screenWidth * 0.015 * _agrandissementVip,
                ),
              ),
            ),
            Positioned(
              right: -screenWidth * 0.005 * _agrandissementVip,
              child: Card(
                color: _vipAccoudoir,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox(
                  height: siegeSize * 0.5,
                  width: screenWidth * 0.015 * _agrandissementVip,
                ),
              ),
            ),
            Positioned(
              top: -screenWidth * 0.008 * _agrandissementVip,
              child: Card(
                color: _vipAccoudoir,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox(
                  height: screenWidth * 0.015 * _agrandissementVip,
                  width: siegeSize * 0.65,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Place VIP occupée ──────────────────────────────────────────────────────────
class PlacesVipReservees extends StatelessWidget {
  const PlacesVipReservees({super.key, required this.numero});
  final int numero;

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double siegeSize = petitEcran
        ? screenWidth * 0.085 * _agrandissementVip
        : screenWidth * 0.095 * _agrandissementVip;

    return Container(
      margin: EdgeInsets.all(screenWidth * 0.003),
      padding: EdgeInsets.all(screenWidth * 0.002),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Card(
            color: _vipSiegeReserve,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            child: SizedBox(
              height: siegeSize,
              width: siegeSize,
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
            left: -screenWidth * 0.005 * _agrandissementVip,
            child: Card(
              color: _vipAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(
                height: siegeSize * 0.5,
                width: screenWidth * 0.015 * _agrandissementVip,
              ),
            ),
          ),
          Positioned(
            right: -screenWidth * 0.005 * _agrandissementVip,
            child: Card(
              color: _vipAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(
                height: siegeSize * 0.5,
                width: screenWidth * 0.015 * _agrandissementVip,
              ),
            ),
          ),
          Positioned(
            top: -screenWidth * 0.008 * _agrandissementVip,
            child: Card(
              color: _vipAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(
                height: screenWidth * 0.015 * _agrandissementVip,
                width: siegeSize * 0.65,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Place chauffeur VIP ────────────────────────────────────────────────────────
class PlacesVipChauffeur extends StatelessWidget {
  const PlacesVipChauffeur({super.key});

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double siegeSize = petitEcran
        ? screenWidth * 0.085 * _agrandissementVip
        : screenWidth * 0.090 * _agrandissementVip;

    return Container(
      margin: EdgeInsets.all(screenWidth * 0.003),
      padding: EdgeInsets.all(screenWidth * 0.002),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Card(
            color: _vipChauffeur,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            child: SizedBox(height: siegeSize, width: siegeSize),
          ),
          Positioned(
            left: -screenWidth * 0.005 * _agrandissementVip,
            child: Card(
              color: _vipAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(
                height: siegeSize * 0.5,
                width: screenWidth * 0.015 * _agrandissementVip,
              ),
            ),
          ),
          Positioned(
            right: -screenWidth * 0.005 * _agrandissementVip,
            child: Card(
              color: _vipAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(
                height: siegeSize * 0.5,
                width: screenWidth * 0.015 * _agrandissementVip,
              ),
            ),
          ),
          Positioned(
            top: -screenWidth * 0.008 * _agrandissementVip,
            child: Card(
              color: _vipAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(
                height: screenWidth * 0.015 * _agrandissementVip,
                width: siegeSize * 0.65,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
