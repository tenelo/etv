import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:etv/config/config.dart';
import 'package:etv/config/responsive.dart';
import 'package:url_launcher/url_launcher.dart';

class LocalisationsDesGars extends StatefulWidget {
  LocalisationsDesGars({super.key});

  @override
  State<LocalisationsDesGars> createState() => _LocalisationsDesGarsState();
}

class _LocalisationsDesGarsState extends State<LocalisationsDesGars> {
  Future<List<Map<String, dynamic>>> infosGares() async {
    try {
      final response = await http
          .get(
            Uri.parse('$kBaseUrl/tarifsAxes_et_infos_gare.php?type=gares'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          return List<Map<String, dynamic>>.from(
            data['tarifs'].map(
              (item) => {
                'ville': item['ville'],
                'description': item['description'],
                'telephone': item['telephone'],
              },
            ),
          );
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    final r = Responsive.ofContext(context);

    return Scaffold(
      backgroundColor: c.homeBackground,
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: infosGares(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: c.homeButtonPrimary),
            );
          }
          if (snapshot.hasError ||
              snapshot.data == null ||
              snapshot.data!.isEmpty) {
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
                    'Aucune donnée disponible',
                    style: TextStyle(
                      color: c.homeTextPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: r.w(0.04), vertical: 12),
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              final info = snapshot.data![index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _carteGare(
                  context,
                  info['ville'],
                  info['description'],
                  info['telephone'],
                  r,
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _carteGare(
    BuildContext context,
    String ville,
    String description,
    String telephone,
    Responsive r,
  ) {
    final c = Config.colors;

    return Container(
      decoration: BoxDecoration(
        color: c.homeCardBackground,
        borderRadius: BorderRadius.circular(r.r(16)),
        border: Border.all(color: c.homeBordurePetiteCarte, width: 1),
      ),
      child: Column(
        children: [
          // ── Header gare ───────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: c.homeButtonPrimary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(r.r(16)),
                topRight: Radius.circular(r.r(16)),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.location_on,
                  color: c.homeButtonPrimary,
                  size: r.sp(18, min: 15, max: 21),
                ),
                const SizedBox(width: 8),
                Text(
                  ville,
                  style: TextStyle(
                    color: c.homeButtonPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: r.sp(14, min: 11, max: 17),
                  ),
                ),
              ],
            ),
          ),
          // ── Description ───────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  description,
                  maxLines: 4,
                  style: TextStyle(
                    color: c.homeTextPrimary.withValues(alpha: 0.75),
                    fontSize: r.sp(12, min: 10, max: 14),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final phoneUri = Uri(scheme: 'tel', path: telephone);
                      if (telephone.trim().isNotEmpty) {
                        await launchUrl(
                          phoneUri,
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    },
                    icon: Icon(
                      Icons.phone_outlined,
                      color: Config.colors.homeAccent,
                      size: r.sp(16, min: 13, max: 19),
                    ),
                    label: Text(
                      'Appeler la gare',
                      style: TextStyle(
                        color: Config.colors.homeAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: c.homeButtonPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(r.r(10)),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
