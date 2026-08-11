// ignore_for_file: unused_local_variable

import 'dart:convert';

import 'package:etv/config/config.dart';
import 'package:intl/intl.dart';

// reuperer la liste des places dejà occupée dans la liste listeDesPlacesOccupees
List<int> listeDesPlacesOccupees = [];
List<int> listeDeVerification = [];
String? idDocPourNetoyage;

class ClasseListeDesPlaces {
  // récupérer la liste des places dejà occupées
  static Future<void> verifierEtRecupererPlaces(
    String _depart,
    String _destination,
    String _date,
    String _heure,
    String _mois,
    String _moisAnnee,
    String _annee,
  ) async {
    try {
      final response = await Connexion.appelHTTP(
        'placesAssises.php',
        body: {'documentId': '$_depart-$_destination}_${_date}_${_heure}_h'},
      );

      if (response['success'] == true) {
        final places = response['places'] as List<dynamic>? ?? [];
        listeDesPlacesOccupees = places
            .map<int>((item) => (item['place'] as int))
            .toList();
      }
    } catch (_) {}
  }
}

//vérifier si une place est occupée ou non, si non occupée ajouter
//à la liste des places occupées si oui retourné 'échèc'
Future<String> verifierEtAjouterPlace(
  String _depart,
  String _destination,
  String _date,
  String _id,
  String _mois,
  String _moisAnnee,
  String _annee,
  String _heure,
  int numeroDePlace,
) async {
  final String documentId = "${_depart}-${_destination}_${_date}_${_heure}_h";
  idDocPourNetoyage = documentId;

  try {
    final response = await Connexion.appelHTTP(
      'process_places_temporaires.php',
      body: {
        'documentId': documentId,
        'places': [numeroDePlace],
      },
    );

    if (response['success'] == true) {
      return 'succès';
    }
    if (response['message'] == 'place_deja_reservee') {
      return 'échec';
    }
    return 'Erreur inattendue';
  } catch (_) {
    return 'Erreur inattendue';
  }
}

// supprimer une place désélectionnée
Future<String> supprimerPlaces(
  String _depart,
  String _destination,
  String _date,
  String _id,
  String _mois,
  String _moisAnnee,
  String _annee,
  String _heure,
  List<int> numerosDePlace,
) async {
  final String documentId = "${_depart}-${_destination}_${_date}_${_heure}_h";
  try {
    final response = await Connexion.appelHTTP(
      'process_places_temporaires.php',
      body: {
        'documentId': documentId,
        'places': numerosDePlace,
        'action': 'supprimer',
      },
    );
    if (response['success'] == true) {
      return 'succès';
    }
  } catch (_) {}
  return 'succès';
}

class ConvertirHeure {
  static String formatDate(String date) {
    DateTime parsedDate;

    DateFormat inputFormat = DateFormat('EEEE d MMMM yyyy', 'fr_FR');
    parsedDate = inputFormat.parse(date);

    return DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(parsedDate);
  }

  static String formatDatePourCalcule(String date) {
    DateTime parsedDate;

    DateFormat inputFormat = DateFormat('EEEE d MMMM yyyy', 'fr_FR');
    parsedDate = inputFormat.parse(date);

    return DateFormat('yyyy-MM-dd', 'fr_FR').format(parsedDate);
  }
}

/*Cette fonction permet de supprimer au lencement da l'application,les places choisies
pour lequels l'utilisateur n'est allé au terme du procecus
cela crée des places occupée dans la table 'Departs' pourtant n'appartenant à aucun
utilisateur.  
*/
Future<void> suppressionPlacesTemporaires() async {
  try {
    await Connexion.appelHTTP(
      'process_places_temporaires.php',
      body: {'action': 'nettoyer'},
    );
  } catch (_) {}
}

Future<List<String>> recupererDestinations() async {
  try {
    final response = await Connexion.appelHTTP('liste_destinations.php');
    if (response['success'] == true) {
      final data = response['destinations'] as List<dynamic>? ?? [];
      return data.map((e) => e.toString()).toList();
    }
  } catch (_) {}
  return [];
}

Future<List<String>> recupererDeparts() async {
  try {
    final response = await Connexion.appelHTTP('liste_departs.php');
    if (response['success'] == true) {
      final data = response['departs'] as List<dynamic>? ?? [];
      return data.map((e) => e.toString()).toList();
    }
  } catch (_) {}
  return [];
}

Future<List<String>> recupererHeuresDeparts() async {
  try {
    final response = await Connexion.appelHTTP('liste_heures.php');
    if (response['success'] == true) {
      final data = response['heures'] as List<dynamic>? ?? [];
      return data.map((e) => e.toString()).toList();
    }
  } catch (_) {}
  return [];
}

Future<List<String>> recupererDestinationsDesAxes(String valeur) async {
  if (valeur.isEmpty) {
    return [];
  }

  try {
    final response = await Connexion.appelHTTP(
      'tarifsAxes_et_infos_gare.php',
      body: {'type': 'tarifs'},
    );

    if (response['success'] == true) {
      final data = response['axes'] as List<dynamic>? ?? [];
      return data
          .whereType<Map<String, dynamic>>()
          .where(
            (item) => (item['axe'] as String?)?.startsWith('$valeur ') == true,
          )
          .map((item) => (item['axe'] as String).split(' ').skip(1).join(' '))
          .toList();
    }
  } catch (_) {}
  return [];
}
