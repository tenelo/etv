import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:etv/config/app_colors.dart';
import 'package:etv/config/config.dart';
import 'package:etv/mes_services/mesFonctions.dart';
import 'package:etv/screens/reservation.dart';
import 'package:etv/services/compte_a_rebours.dart';
import 'package:ticket_material/ticket_material.dart';

class Tickets extends StatefulWidget {
  const Tickets({
    super.key,
    required this.idDate,
    required this.nombreDeTicket,
    required this.place,
    required this.id,
    required this.nom,
    required this.contact,
    required this.date,
    required this.mois,
    required this.heure,
    required this.destination,
    required this.depart,
    required this.prixDuTicket,
    required this.moisAnnee,
    required this.annee,
    this.typeVoyage = 'standard',
    this.documentId,
  });
  final String idDate;
  final String id;
  final int nombreDeTicket;
  final List<int> place;
  final String nom;
  final String contact;
  final String date;
  final String mois;
  final String moisAnnee;
  final String annee;
  final String heure;
  final String destination;
  final String depart;
  final int prixDuTicket;
  final String typeVoyage;
  final String? documentId;

  @override
  State<Tickets> createState() => _TicketsState();
}

class _TicketsState extends State<Tickets> {
  bool _isLoading = false;
  bool _isNavigating = false;

  // Ticket VIP = or ETV ; ticket standard = rouge ETV.
  bool get _isVip => widget.typeVoyage == 'vip';
  Color get _fondTicket => _isVip
      ? Config.colors.couleurSecondaireA
      : Config.colors.authButtonDisabled;
  Color get _texteTicket =>
      _isVip ? Config.colors.homeTextPrimary : Colors.white;
  Color get _libelleTicket => _isVip
      ? Config.colors.homeTextPrimary.withValues(alpha: 0.70)
      : Colors.white70;

  @override
  void dispose() {
    // Ne pas nettoyer si l'utilisateur navigue vers une autre page
    if (!_isNavigating) {
      _netoyageEnCasDeFermeture();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    return PopScope(
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop && !_isNavigating) await _netoyageEnCasDeFermeture();
      },
      child: Scaffold(
        backgroundColor: Config.colors.homeBackground,
        appBar: AppBar(
          toolbarHeight: 40,
          centerTitle: true,
          title: const Text(
            'Ticket(s) commandé(s)',
            style: TextStyle(color: Colors.white),
          ),
          iconTheme: IconThemeData(color: c.homeAccent),
          backgroundColor: c.authButtonDisabled,
          // Temps restant du compte à rebours démarré au choix des places.
          actions: [
            TempsRestant(
              couleur: c.couleurSecondaireA,
              couleurUrgente: Colors.red,
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView.builder(
              itemCount: widget.nombreDeTicket,
              itemBuilder: (BuildContext context, int index) {
                int numDePlace = widget.place[index];
                listeDeVerification.add(
                  numDePlace,
                ); // Ajoute les places à vérifier
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: TicketMaterial(
                    height: 100,
                    colorBackground: _fondTicket,
                    colorShadow: Colors.white,
                    shadowSize: 2,
                    radiusBorder: 8,
                    leftChild: _buildLeft(
                      widget.id,
                      widget.nom,
                      widget.contact,
                      widget.date,
                      widget.heure,
                      numDePlace,
                    ),
                    rightChild: _buildRight(),
                  ),
                );
              },
            ),
          ),
        ),
        floatingActionButton: Container(
          margin: const EdgeInsets.only(bottom: 20.0),
          width: MediaQuery.of(context).size.width * 0.55,
          child: ElevatedButton(
            onPressed: () async {
              DateFormat formatInitiale = DateFormat(
                'EEEE d MMMM yyyy',
                'fr_FR',
              );
              DateTime dateCalcule = formatInitiale.parse(widget.date);
              String dateformatee = DateFormat(
                'yyyy-MM-dd HH:mm:ss',
              ).format(dateCalcule);
              DateTime dateFormatee = DateTime.parse(dateformatee).toUtc();

              if (mounted) {
                setState(() {
                  _isLoading = true;
                  _isNavigating = true;
                });
              }

              if (widget.nombreDeTicket == 0) {
                if (mounted) {
                  setState(() {
                    _isLoading = false;
                    _isNavigating = false;
                  });
                }
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return AlertDialog(
                      content: const Text('Aucun ticket en cours'),
                      actions: <Widget>[
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            Navigator.of(context).pop();
                          },
                          child: const Text('OK'),
                        ),
                      ],
                    );
                  },
                );
              } else {
                await Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => Reservation(
                      idDate: widget.idDate,
                      nombreDeTicket: widget.nombreDeTicket,
                      prixUnitaire: widget.prixDuTicket,
                      id: widget.id,
                      place: widget.place,
                      nom: widget.nom,
                      contact: widget.contact,
                      date: widget.date,
                      heure: widget.heure,
                      destination: widget.destination,
                      depart: widget.depart,
                      mois: widget.mois,
                      moisAnnee: widget.moisAnnee,
                      annee: widget.annee,
                      datePourCalcule: dateFormatee,
                      typeVoyage: widget.typeVoyage,
                      documentId: widget.documentId,
                    ),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Config.colors.authButtonDisabled,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30.0),
              ),
            ),
            child: _isLoading
                ? const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  )
                : const Text(
                    "Réserver maintenant",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      ),
    );
  }

  Widget _buildLeft(
    String id,
    String nom,
    String contact,
    String date,
    String heure,
    int? numeroDePlace,
  ) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, top: 8, right: 2, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Départ du : ",
                      style: TextStyle(
                        decorationColor: Colors.white,
                        fontWeight: FontWeight.bold,
                        color: _libelleTicket,
                      ),
                    ),
                    Text(
                      date,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _texteTicket,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Heure de départ : ",
                      style: TextStyle(
                        decorationColor: Colors.white,
                        fontWeight: FontWeight.bold,
                        color: _libelleTicket,
                      ),
                    ),
                    Text(
                      formaterHeure(heure),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _texteTicket,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Siège : ",
                      style: TextStyle(
                        fontSize: 16,
                        decorationColor: Colors.white,
                        fontWeight: FontWeight.bold,
                        color: _libelleTicket,
                      ),
                    ),
                    Text(
                      "N° $numeroDePlace",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _texteTicket,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRight() {
    // Logo lisible : or sur ticket rouge, rouge sur ticket or (VIP).
    final Color couleurLogo = _isVip
        ? Config.colors.authButtonDisabled
        : Config.colors.couleurSecondaireA;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "ETV",
            style: TextStyle(
              color: couleurLogo,
              fontFamily: 'Lobster',
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (_isVip) Icon(kIconeVip, color: couleurLogo, size: 18),
        ],
      ),
    );
  }

  // Ne libere PAS les places cote serveur : cette responsabilite est geree
  // par ChoixPlaces/ChoixPlacesVip (plus bas dans la pile de navigation),
  // via dispose()/liberer_places. Cette fonction ne fait que vider la
  // liste de verification locale a cet ecran.
  Future<bool> _netoyageEnCasDeFermeture() async {
    listeDeVerification.clear();
    return true;
  }
}
