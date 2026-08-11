import 'package:flutter/material.dart';
import 'package:etv/config/config.dart';
import 'package:etv/config/responsive.dart';
import 'package:etv/screens/infosPrix.dart';
import 'package:etv/screens/localisation.dart';

class Informations extends StatefulWidget {
  const Informations({super.key});

  @override
  State<Informations> createState() => _InformationsState();
}

class _InformationsState extends State<Informations> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [LocalisationsDesGars(), InformationPrix()];

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    final r = Responsive.ofContext(context);

    return Scaffold(
      backgroundColor: c.homeBackground,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // ── Navigation Rail ────────────────────────────────────────
          ClipRRect(
            borderRadius: BorderRadius.circular(r.r(20)),
            child: SizedBox(
              height: r.h(0.30),
              child: NavigationRail(
                groupAlignment: 0.0,
                indicatorColor: c.homeAccent,
                backgroundColor: c.homeButtonPrimary,
                selectedIndex: _selectedIndex,
                onDestinationSelected: (int index) {
                  setState(() => _selectedIndex = index);
                },
                labelType: NavigationRailLabelType.all,
                selectedIconTheme: IconThemeData(
                  color: Colors.white,
                  size: r.sp(26, min: 21, max: 31),
                ),
                unselectedIconTheme: IconThemeData(
                  color: Colors.white,
                  size: r.sp(22, min: 18, max: 26),
                ),
                selectedLabelTextStyle: TextStyle(
                  color: c.homeAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: r.sp(11, min: 9, max: 13),
                ),
                unselectedLabelTextStyle: TextStyle(
                  color: Colors.white,
                  fontSize: r.sp(10, min: 8, max: 12),
                ),
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.location_on_outlined),
                    label: Text('Nos Gares'),
                    padding: EdgeInsets.symmetric(vertical: 8),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.attach_money_outlined),
                    label: Text('Nos Tarifs'),
                    padding: EdgeInsets.symmetric(vertical: 8),
                  ),
                ],
              ),
            ),
          ),
          // ── Page sélectionnée ──────────────────────────────────────
          Expanded(child: _pages[_selectedIndex]),
        ],
      ),
    );
  }
}
