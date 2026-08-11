import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:etv/config/config.dart';
import 'package:etv/config/responsive.dart';
import 'package:etv/models/models.dart';

// ── VIP constants ─────────────────────────────────────────────────────────────
final Color vertVIP = const Color.fromARGB(255, 2, 136, 80);

// ── Helper: parse "Ferké Abidjan" → (depart, destination) ────────────────────
(String, String) _parseAxe(String axe) {
  final parts = axe.trim().split(' ');
  if (parts.length < 2) return (axe, axe);
  return (parts[0], parts.sublist(1).join(' '));
}

class InformationPrix extends StatelessWidget {
  const InformationPrix({super.key});

  // ── Standard prices ───────────────────────────────────────────────────────
  Future<List<InfosTarifs>> _chargerStandard() async {
    try {
      final response = await http
          .get(
            Uri.parse('$kBaseUrl/tarifsAxes_et_infos_gare.php?type=tarifs'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final Map<String, InfosTarifs> axesUniques = {};
          for (var item in data['tarifs']) {
            final List<String> axeSplit = (item['axe'] as String).split(' ');
            if (axeSplit.length < 2) continue;
            final String depart = axeSplit[0];
            final String destination = axeSplit[1];
            final List<String> tridAxe = [depart, destination]..sort();
            final String axeTrie = tridAxe.join('-');
            if (!axesUniques.containsKey(axeTrie)) {
              axesUniques[axeTrie] = InfosTarifs(
                depart,
                destination,
                item['prix'] as int,
              );
            }
          }
          return axesUniques.values.toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  // ── VIP prices ────────────────────────────────────────────────────────────
  Future<List<InfosTarifs>> _chargerVip() async {
    try {
      final response = await http
          .get(
            Uri.parse('$kBaseUrl/prixTickets.php?type=vip'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final Map<String, InfosTarifs> axesUniques = {};
          for (var item in data['prix']) {
            final (depart, destination) = _parseAxe(item['axe'] as String);
            final List<String> tridAxe = [depart, destination]..sort();
            final String axeTrie = tridAxe.join('-');
            if (!axesUniques.containsKey(axeTrie)) {
              axesUniques[axeTrie] = InfosTarifs(
                depart,
                destination,
                item['prix'] as int,
              );
            }
          }
          return axesUniques.values.toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    final r = Responsive.ofContext(context);

    return Scaffold(
      backgroundColor: c.homeBackground,
      body: FutureBuilder<List<List<InfosTarifs>>>(
        future: Future.wait([_chargerStandard(), _chargerVip()]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: c.homeButtonPrimary),
            );
          }

          final standard = snapshot.data?[0] ?? [];
          final vip = snapshot.data?[1] ?? [];

          if (standard.isEmpty && vip.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.wifi_off_outlined,
                    color: c.homeButtonPrimary.withValues(alpha: 0.3),
                    size: r.sp(48, min: 38, max: 58),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Aucun tarif disponible',
                    style: TextStyle(
                      color: c.homeTextPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: EdgeInsets.symmetric(horizontal: r.w(0.04), vertical: 12),
            children: [
              // ── Section STANDARD ────────────────────────────────────────
              if (standard.isNotEmpty) ...[
                _enteteSection(
                  'TARIFS STANDARD',
                  Icons.directions_bus_outlined,
                  c.homeButtonPrimary,
                  r,
                ),
                const SizedBox(height: 10),
                ...standard.map(
                  (tarif) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _carteStandard(tarif, r, c),
                  ),
                ),
              ],

              // ── Section VIP ─────────────────────────────────────────────
              if (vip.isNotEmpty) ...[
                const SizedBox(height: 8),
                _enteteSection(
                  'TARIFS VIP',
                  Icons.star_rounded,
                  const Color.fromARGB(255, 1, 130, 67),
                  r,
                ),
                const SizedBox(height: 10),
                ...vip.map(
                  (tarif) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _carteVip(tarif, r, c),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  // ── En-tête de section ────────────────────────────────────────────────────
  Widget _enteteSection(
    String titre,
    IconData icone,
    Color couleur,
    Responsive r,
  ) {
    return Row(
      children: [
        Icon(icone, color: couleur, size: r.sp(18, min: 15, max: 21)),
        const SizedBox(width: 8),
        Text(
          titre,
          style: TextStyle(
            color: couleur,
            fontSize: r.sp(13, min: 11, max: 15),
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Divider(color: couleur.withValues(alpha: 0.3))),
      ],
    );
  }

  // ── Carte Standard ────────────────────────────────────────────────────────
  Widget _carteStandard(InfosTarifs tarif, Responsive r, dynamic c) {
    return Container(
      decoration: BoxDecoration(
        color: c.homeCardBackground,
        borderRadius: BorderRadius.circular(r.r(16)),
        border: Border.all(color: c.homeBordurePetiteCarte, width: 1),
      ),
      child: Column(
        children: [
          // Header ETV
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: c.homeButtonPrimary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(r.r(16)),
                topRight: Radius.circular(r.r(16)),
              ),
            ),
            child: Center(
              child: Text(
                'ETV',
                style: TextStyle(
                  color: c.homeButtonPrimary,
                  fontFamily: 'Lobster',
                  fontSize: r.sp(17, min: 14, max: 20),
                  letterSpacing: 4,
                ),
              ),
            ),
          ),
          // Trajet
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Flexible(
                      child: Text(
                        tarif.depart,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.homeButtonPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: r.sp(13, min: 11, max: 16),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.sync_alt_outlined,
                      color: c.homeButtonPrimary,
                      size: r.sp(18, min: 15, max: 21),
                    ),
                    Flexible(
                      child: Text(
                        tarif.destination,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.homeButtonPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: r.sp(13, min: 11, max: 16),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Flexible(
                      child: Text(
                        tarif.destination,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.homeTextPrimary.withValues(alpha: 0.6),
                          fontSize: r.sp(12, min: 10, max: 14),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.sync_alt_outlined,
                      color: c.homeTextPrimary.withValues(alpha: 0.3),
                      size: r.sp(16, min: 13, max: 19),
                    ),
                    Flexible(
                      child: Text(
                        tarif.depart,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.homeTextPrimary.withValues(alpha: 0.6),
                          fontSize: r.sp(12, min: 10, max: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 0, color: c.homeBordurePetiteCarte),
          // Prix
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: c.homeAccent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(r.r(16)),
                bottomRight: Radius.circular(r.r(16)),
              ),
            ),
            child: Center(
              child: Text(
                '${tarif.prix} FCFA',
                style: TextStyle(
                  color: c.homeButtonPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: r.sp(16, min: 13, max: 19),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Carte VIP ─────────────────────────────────────────────────────────────
  Widget _carteVip(InfosTarifs tarif, Responsive r, dynamic c) {
    return Container(
      decoration: BoxDecoration(
        color: c.homeCardBackground,
        borderRadius: BorderRadius.circular(r.r(16)),
        border: Border.all(color: c.homeBordurePetiteCarte, width: 1),
      ),
      child: Column(
        children: [
          // Header VIP
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 210, 248, 230),

              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(r.r(16)),
                topRight: Radius.circular(r.r(16)),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.star_rounded,
                  color: vertVIP,
                  size: r.sp(16, min: 13, max: 19),
                ),
                const SizedBox(width: 6),
                Text(
                  'ETV VIP',
                  style: TextStyle(
                    color: const Color.fromARGB(255, 1, 130, 67),
                    fontFamily: 'Lobster',
                    fontSize: r.sp(17, min: 14, max: 20),
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.star_rounded,
                  color: vertVIP,
                  size: r.sp(16, min: 13, max: 19),
                ),
              ],
            ),
          ),
          // Trajet
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Flexible(
                      child: Text(
                        tarif.depart,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: const Color.fromARGB(255, 1, 130, 67),
                          fontWeight: FontWeight.bold,
                          fontSize: r.sp(13, min: 11, max: 16),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.sync_alt_outlined,
                      color: const Color.fromARGB(255, 1, 130, 67),
                      size: r.sp(18, min: 15, max: 21),
                    ),
                    Flexible(
                      child: Text(
                        tarif.destination,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: const Color.fromARGB(255, 1, 130, 67),
                          fontWeight: FontWeight.bold,
                          fontSize: r.sp(13, min: 11, max: 16),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Flexible(
                      child: Text(
                        tarif.destination,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.homeTextPrimary.withValues(
                            alpha: 0.6,
                          ), // ← Changé
                          fontSize: r.sp(12, min: 10, max: 14),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.sync_alt_outlined,
                      color: c.homeTextPrimary.withValues(
                        alpha: 0.3,
                      ), // ← Changé
                      size: r.sp(16, min: 13, max: 19),
                    ),
                    Flexible(
                      child: Text(
                        tarif.depart,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.homeTextPrimary.withValues(
                            alpha: 0.6,
                          ), // ← Changé
                          fontSize: r.sp(12, min: 10, max: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 0, color: const Color.fromARGB(255, 1, 130, 67)),
          // Prix
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: c.homeAccent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(r.r(16)),
                bottomRight: Radius.circular(r.r(16)),
              ),
            ),
            child: Center(
              child: Text(
                '${tarif.prix} FCFA',
                style: TextStyle(
                  color: const Color.fromARGB(255, 1, 130, 67),
                  fontWeight: FontWeight.bold,
                  fontSize: r.sp(16, min: 13, max: 19),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
