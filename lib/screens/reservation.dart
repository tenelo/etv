import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:etv/bloc/bloc.dart';
import 'package:etv/bloc/event.dart';
import 'package:etv/config/app_colors.dart';
import 'package:etv/config/config.dart';
import 'package:etv/mes_services/mesFonctions.dart';
import 'package:etv/services/api_client.dart';
import 'package:etv/services/compte_a_rebours.dart';

class Reservation extends StatefulWidget {
  const Reservation({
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
    // Par défaut, le type de voyage est 'standard'. Si c'est une réservation VIP, il faut passer 'vip' lors de la création de l'instance.
    this.typeVoyage = 'standard',
    this.documentId,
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
  final String typeVoyage;
  final String? documentId;

  @override
  State<Reservation> createState() => _ReservationState();
}

class _ReservationState extends State<Reservation> {
  bool _isLoading = false;
  bool _isNavigating = false;

  bool get _isVip => widget.typeVoyage == 'vip';

  @override
  void dispose() {
    if (!_isNavigating) _nettoyer();
    super.dispose();
  }
  // dans le payload, on envoie un documentId unique pour chaque réservation, basé sur le trajet, la date, l'heure et l'idDate. Cela permettra aux admins de suivre les réservations en temps réel et d'identifier facilement chaque ticket acheté.
  // typeVoyage est envoyé pour différencier les réservations VIP des standard, ce qui peut être utile pour les statistiques et la gestion des places.
  // par defaut, le statut est 'valide' et l'etatScanne est 'nonScanné', ce qui correspond à une réservation fraîchement confirmée. Ces champs pourront être mis à jour plus tard par les admins lors du processus de validation et de scan des tickets.
  // le typeVoyage par défaut est 'standard',

  Future<bool> _afficherConfirmation() async {
    final c = Config.colors;
    final bool vip = _isVip;
    final Color accent = vip ? c.couleurSecondaireA : c.homeButtonPrimary;
    // Texte lisible sur l'en-tete : sombre sur l'or ETV, blanc sur le rouge.
    final Color surEntete = vip ? c.homeTextPrimary : Colors.white;
    final int total = widget.prixUnitaire * widget.nombreDeTicket;
    final String totalFmt = total.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]} ',
    );

    final resultat = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: Container(
            decoration: BoxDecoration(
              color: c.homeCardBackground,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // En-tete degrade
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: vip
                          ? [c.couleurSecondaireA, c.couleurSecondaireB]
                          : [c.homeHeaderTop, c.homeButtonPrimary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (vip) ...[
                              Icon(kIconeVip, color: surEntete, size: 14),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              vip ? 'VIP' : 'STANDARD',
                              style: TextStyle(
                                color: surEntete,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Trajet complet : reduit si besoin, jamais tronque
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.depart,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                color: surEntete,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                color: surEntete,
                                size: 20,
                              ),
                            ),
                            Text(
                              widget.destination,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                color: surEntete,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${widget.date} · ${formaterHeure(widget.heure)} h',
                        style: TextStyle(
                          color: surEntete.withValues(alpha: 0.9),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Corps
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                  child: Column(
                    children: [
                      //_ligneRecap(c, Icons.person_outline_rounded, 'Passager', widget.nom),
                      const SizedBox(height: 12),
                      _ligneRecap(
                        c,
                        Icons.confirmation_number_outlined,
                        'Tickets',
                        '${widget.nombreDeTicket}',
                      ),
                      const SizedBox(height: 16),
                      Container(
                        height: 1,
                        color: c.homeTextPrimary.withValues(alpha: 0.08),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Total',
                            style: TextStyle(
                              color: c.homeTextPrimary.withValues(alpha: 0.6),
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '$totalFmt FCFA',
                            style: TextStyle(
                              color: accent,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Boutons
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: c.homeTextPrimary.withValues(alpha: 0.2),
                              ),
                            ),
                          ),
                          child: Text(
                            'Annuler',
                            style: TextStyle(
                              color: c.homeTextPrimary.withValues(alpha: 0.7),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: vip
                                ? c.homeTextPrimary
                                : Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Valider',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    return resultat == true;
  }

  Widget _ligneRecap(dynamic c, IconData icon, String label, String valeur) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: c.homeButtonPrimary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: c.homeButtonPrimary, size: 18),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            color: c.homeTextPrimary.withValues(alpha: 0.5),
            fontSize: 13,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            valeur,
            style: TextStyle(
              color: c.homeTextPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Future<void> _confirmerReservation() async {
    if (_isLoading || !mounted) return;
    // Temps écoulé : ne rien envoyer, les places ne sont plus réservées.
    if (CompteARebours.instance.estEcoule) {
      CompteARebours.instance.expirer();
      return;
    }
    setState(() => _isLoading = true);

    try {
      final payload = {
        'documentId':
            (widget.documentId != null && widget.documentId!.isNotEmpty)
            ? widget.documentId!
            : '${widget.depart}-${widget.destination}_${widget.idDate}_${widget.heure}_h',
        'idUtilisateur': widget.id,
        'nom': widget.nom,
        'telephone': widget.contact,
        'date': widget.date,
        'heure': widget.heure,
        'depart': widget.depart,
        'destination': widget.destination,
        'prixDuTicket': widget.prixUnitaire,
        'places': widget.place,
        'statut': 'valide',
        'etatScanne': 'nonScanné',
        'datePourCalcule': widget.datePourCalcule.toIso8601String(),
        'typeVoyage': widget.typeVoyage,
      };

      final response = await ApiClient.instance.post(
        'ajouterTickets.php',
        body: payload,
        timeout: const Duration(seconds: 10),
      );

      // Le backend précise la cause d'un refus dans data['code'].
      Map<String, dynamic>? data;
      try {
        final brut = json.decode(response.body);
        if (brut is Map<String, dynamic>) data = brut;
      } catch (_) {}
      final String? code = data?['code']?.toString();

      if (code == 'places_expirees') {
        // Le serveur a déjà libéré les places : même traitement qu'à zéro.
        CompteARebours.instance.expirer();
        return;
      }
      if (code == 'places_vendues') {
        if (mounted) _afficherPlacesVendues();
        return;
      }

      if (response.statusCode == 200 && data != null) {
        if (data['success'] == true) {
          // Réservation enregistrée : le compte à rebours s'arrête.
          CompteARebours.instance.arreter();
          listeDeVerification.clear();

          if (mounted) {
            final bloc = BlocProvider.of<BlocCompteur>(context);
            bloc.add(EventInitialise());
            setState(() => _isNavigating = true);
            _afficherSucces();
            Navigator.popUntil(context, (route) => route.isFirst);
          }
        } else {
          if (mounted) _afficherErreur();
        }
      } else {
        if (mounted) _afficherErreur();
      }
    } catch (_) {
      if (mounted) _afficherErreur();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _afficherSucces() {
    final c = Config.colors;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        backgroundColor: c.couleurSecondaireA,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            Icon(
              Icons.check_circle_outline,
              color: c.homeTextPrimary,
              size: 18,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'Réservation confirmée avec succès !',
                style: TextStyle(
                  color: c.homeTextPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _afficherPlacesVendues() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: const Text(
          "Une ou plusieurs places viennent d'être vendues. "
          "Merci de choisir d'autres places.",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  void _afficherErreur() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: const Text(
          'La réservation a échoué. Réessayez.',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  // Ne libere PAS les places cote serveur : cette responsabilite est geree
  // par ChoixPlaces/ChoixPlacesVip (plus bas dans la pile de navigation).
  Future<void> _nettoyer() async {
    listeDeVerification.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    final double screenW = MediaQuery.of(context).size.width;

    final Color headerTop = c.authButtonDisabled;
    final Color headerBot = c.authButtonDisabled;
    final Color accentColor = _isVip
        ? c.couleurSecondaireA
        : c.authButtonDisabled;
    final int total = widget.prixUnitaire * widget.nombreDeTicket;

    return PopScope(
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop && !_isNavigating) await _nettoyer();
      },
      child: Scaffold(
        backgroundColor: c.homeBackground,
        body: CustomScrollView(
          slivers: [
            // ── AppBar ──────────────────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 180,
              pinned: true,
              backgroundColor: headerBot,
              iconTheme: IconThemeData(color: c.homeAccent),
              // Temps restant du compte à rebours démarré au choix des places.
              actions: [
                TempsRestant(
                  couleur: c.couleurSecondaireA,
                  couleurUrgente: Colors.red,
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(color: headerTop),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Badge type voyage ──────────────────────────────
                          if (_isVip)
                            Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: c.couleurSecondaireA,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    kIconeVip,
                                    color: c.homeTextPrimary,
                                    size: 12,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'VIP',
                                    style: TextStyle(
                                      color: c.homeTextPrimary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          // ── Trajet ─────────────────────────────────────────
                          // Trajet complet : reduit si besoin, jamais tronque
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.depart,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    color: _isVip
                                        ? c.couleurSecondaireA
                                        : Colors.white,
                                    fontSize: screenW * 0.055,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    color: _isVip
                                        ? c.couleurSecondaireA
                                        : Colors.white,
                                    size: 20,
                                  ),
                                ),
                                Text(
                                  widget.destination,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    color: _isVip
                                        ? c.couleurSecondaireA
                                        : Colors.white,
                                    fontSize: screenW * 0.055,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          // ── Date · Heure ───────────────────────────────────
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                color: Colors.white.withValues(alpha: 0.65),
                                size: 13,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                widget.date,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Icon(
                                Icons.access_time_outlined,
                                color: Colors.white.withValues(alpha: 0.65),
                                size: 13,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${formaterHeure(widget.heure)} h',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 12,
                                ),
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

            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: screenW * 0.05,
                  vertical: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Récapitulatif ─────────────────────────────────────────
                    _sectionLabel('Récapitulatif', c),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: c.homeCardBackground,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: accentColor.withValues(alpha: 0.08),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _recapLigne(
                            Icons.person_outline,
                            'Passager',
                            widget.nom,
                            c,
                            isFirst: true,
                          ),
                          _divider(c),
                          _recapLigne(
                            Icons.phone_outlined,
                            'Contact',
                            widget.contact,
                            c,
                          ),
                          _divider(c),
                          _recapLigne(
                            Icons.confirmation_number_outlined,
                            'Ticket(s)',
                            '${widget.nombreDeTicket} ticket${widget.nombreDeTicket > 1 ? 's' : ''}',
                            c,
                          ),
                          _divider(c),
                          _recapLigne(
                            _isVip
                                ? kIconeVip
                                : Icons.airline_seat_recline_normal_outlined,
                            'Classe',
                            _isVip ? 'VIP' : 'Standard',
                            c,
                            valueColor: _isVip ? c.couleurSecondaireB : null,
                          ),
                          _divider(c),
                          // ── Total ──────────────────────────────────────────
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: accentColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.receipt_outlined,
                                    color: accentColor,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    'Total',
                                    style: TextStyle(
                                      color: c.homeTextPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${_formatPrix(total)} FCFA',
                                  style: TextStyle(
                                    color: accentColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 17,
                                  ),
                                ),
                              ],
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
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: Container(
          margin: EdgeInsets.symmetric(horizontal: screenW * 0.05),
          width: screenW,
          child: FilledButton.icon(
            onPressed: _isLoading
                ? null
                : () async {
                    final ok = await _afficherConfirmation();
                    if (ok) await _confirmerReservation();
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
                : const Icon(Icons.check_circle_outline_rounded, size: 20),
            label: Text(
              _isLoading
                  ? 'Confirmation en cours...'
                  : 'Confirmer la réservation',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: _isLoading
                  ? accentColor.withValues(alpha: 0.5)
                  : accentColor,
              foregroundColor: _isVip ? c.homeTextPrimary : Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // // ── Siège tile ─────────────────────────────────────────────────────────────
  // Widget _siegeTile(int numero, Color accent, dynamic c) {
  //   return Padding(
  //     padding: const EdgeInsets.only(bottom: 8),
  //     child: Container(
  //       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  //       decoration: BoxDecoration(
  //         color: c.homeCardBackground,
  //         borderRadius: BorderRadius.circular(14),
  //         border: Border.all(color: accent.withValues(alpha: 0.25), width: 1),
  //       ),
  //       child: Row(
  //         children: [
  //           Container(
  //             width: 36,
  //             height: 36,
  //             decoration: BoxDecoration(
  //               color: accent.withValues(alpha: 0.1),
  //               borderRadius: BorderRadius.circular(10),
  //             ),
  //             child: Icon(Icons.event_seat_outlined, color: accent, size: 18),
  //           ),
  //           const SizedBox(width: 14),
  //           Text(
  //             'Siège $numero',
  //             style: TextStyle(
  //               color: c.homeTextPrimary,
  //               fontWeight: FontWeight.w600,
  //               fontSize: 14,
  //             ),
  //           ),
  //           const Spacer(),
  //           Container(
  //             padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  //             decoration: BoxDecoration(
  //               color: accent.withValues(alpha: 0.1),
  //               borderRadius: BorderRadius.circular(20),
  //             ),
  //             child: Text(
  //               '${_formatPrix(widget.prixUnitaire)} FCFA',
  //               style: TextStyle(
  //                 color: accent,
  //                 fontSize: 12,
  //                 fontWeight: FontWeight.w600,
  //               ),
  //             ),
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  // ── Ligne récapitulatif ────────────────────────────────────────────────────
  Widget _recapLigne(
    IconData icon,
    String label,
    String value,
    dynamic c, {
    bool isFirst = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: EdgeInsets.only(top: isFirst ? 4 : 0),
      child: ListTile(
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Config.colors.homeButtonPrimary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Config.colors.homeButtonPrimary, size: 18),
        ),
        title: Text(
          label,
          style: TextStyle(
            color: c.homeTextPrimary.withValues(alpha: 0.45),
            fontSize: 11,
          ),
        ),
        subtitle: Text(
          value,
          style: TextStyle(
            color: valueColor ?? c.homeTextPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
    );
  }

  Widget _divider(dynamic c) => Divider(
    height: 1,
    thickness: 0.6,
    indent: 68,
    endIndent: 16,
    color: c.homeTextPrimary.withValues(alpha: 0.07),
  );

  Widget _sectionLabel(String text, dynamic c) => Text(
    text.toUpperCase(),
    style: TextStyle(
      color: c.homeTextPrimary.withValues(alpha: 0.45),
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.1,
    ),
  );

  String _formatPrix(int prix) {
    final f = prix.toString();
    if (f.length <= 3) return f;
    final buf = StringBuffer();
    final mod = f.length % 3;
    if (mod != 0) buf.write(f.substring(0, mod));
    for (int i = mod; i < f.length; i += 3) {
      if (buf.isNotEmpty) buf.write(' ');
      buf.write(f.substring(i, i + 3));
    }
    return buf.toString();
  }
}
