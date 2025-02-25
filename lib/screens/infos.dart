// ignore_for_file: unused_local_variable

import 'package:etv/config/config.dart';
import 'package:etv/screens/infosPrix.dart';
import 'package:etv/screens/localisation.dart';
import 'package:flutter/material.dart';

class Informations extends StatefulWidget {
  const Informations({super.key});

  @override
  State<Informations> createState() => _InformationsState();
}

class _InformationsState extends State<Informations> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    LocalisationsDesGars(),
    InformationPrix(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Row(
          children: <Widget>[
            NavigationRail(
              groupAlignment: 0.0,
              indicatorColor: Config.colors.couleurPrimaireA,
              backgroundColor: const Color.fromARGB(255, 205, 152, 157),
              selectedIndex: _selectedIndex,
              onDestinationSelected: (int index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              labelType: NavigationRailLabelType.all,
              destinations: <NavigationRailDestination>[
                NavigationRailDestination(
                  icon: Icon(Icons.location_on_outlined, color: Colors.white),
                  label: Text(
                    'Nos Gares',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  padding: EdgeInsets.symmetric(vertical: 20), // Espacement
                ),
                NavigationRailDestination(
                  icon: Icon(
                    Icons.attach_money_outlined,
                    color: Colors.white,
                  ),
                  label: Text(
                    'Nos tarifs',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            // Affichage de la page sélectionnée
            Expanded(
              child: _pages[_selectedIndex],
            ),
          ],
        ),
      ),
    );
  }
}
