import 'dart:math';

import 'package:etv/bloc/bloc.dart';
import 'package:etv/config/config.dart';
import 'package:etv/firebase_options.dart';
import 'package:etv/screens/home.dart';
import 'package:etv/screens/termesDutilisation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime? dateActuelle = DateTime.now();
DateTime? aujourdhui =
    DateTime.utc(dateActuelle!.year, dateActuelle!.month, dateActuelle!.day);
DateTime? dateDemain = DateTime.utc(
    dateActuelle!.year, dateActuelle!.month, dateActuelle!.day + 1);
DateTime? dateApresDemain = DateTime.utc(
    dateActuelle!.year, dateActuelle!.month, dateActuelle!.day + 2);
String? dateFormatee, idMois, idMoisAnnee, idAnnee;

final user = FirebaseAuth.instance.currentUser;

int? tailleEcran;
void main() async {
  // S'assure que les bindings sont initialisés avant toute opération asynchrone
  WidgetsFlutterBinding.ensureInitialized();

  // Désactive la rotation de l'écran en mode paysage
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialise Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Lance l'application une fois que tout est prêt
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    tailleEcran = calculeTailleEcran(context).round();
    return BlocProvider(
      create: (context) => BlocCompteur(),
      child: MaterialApp(
        title: 'ETV',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
              //const Color.fromARGB(255, 183, 154, 58)
              seedColor: Config.colors.couleurSecondaireA),
          useMaterial3: true,
        ),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('fr', ''),
        ],
        home: const MonSplashScreen(),
      ),
    );
  }
}

class MonSplashScreen extends StatefulWidget {
  const MonSplashScreen({super.key});

  @override
  State<MonSplashScreen> createState() => _MonSplashScreenState();
}

class _MonSplashScreenState extends State<MonSplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fontSizeAnimation;
  @override
  void initState() {
    super.initState();
    _navigateBasedOnTermsAcceptance();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: 2),
    )..forward();

    _fontSizeAnimation = Tween<double>(begin: 20.0, end: 60.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  Future<void> _navigateBasedOnTermsAcceptance() async {
    await Future.delayed(Duration(seconds: 2));
    _checkTermsAcceptance(context);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Config.colors.couleurPrimaireB,
      appBar: AppBar(
        iconTheme: IconThemeData(
          color: Config.colors.couleurSecondaireA,
        ),
        backgroundColor: Config.colors.couleurPrimaireB,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Center(
              child: AnimatedBuilder(
                animation: _fontSizeAnimation,
                builder: (context, child) {
                  return Text(
                    'ETV',
                    style: TextStyle(
                        wordSpacing: 15,
                        letterSpacing: 5,
                        fontSize: _fontSizeAnimation.value,
                        fontFamily: 'Playfair Display',
                        color: Config.colors.couleurSecondaireA),
                  );
                },
              ),
            ),
            SizedBox(height: 40),
            SpinKitSpinningLines(
              itemCount: 5,
              lineWidth: 4,
              color: Config.colors.couleurSecondaireA,
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _checkTermsAcceptance(BuildContext ctx) async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  bool termsAccepted = prefs.getBool('termesAccepté') ?? false;

  if (termsAccepted) {
    if (tailleEcran! >= 6) {
      // Si les termes sont déjà acceptés, naviguez directement vers l'application principale
      Navigator.of(ctx).pushReplacement(
        MaterialPageRoute(builder: (context) => const Home()),
      );
    } else {
      //petits écrans , moins de 6 pouces

      /*Navigator.of(ctx).pushReplacement(
        MaterialPageRoute(builder: (context) => const Home2()),
      );*/
    }
  } else {
    // Si les termes ne sont pas acceptés, naviguez vers la page des termes d'utilisation
    Navigator.of(ctx).pushReplacement(
      MaterialPageRoute(
          builder: (context) => const AccepterTermesDutilisations()),
    );
  }
}

double calculeTailleEcran(BuildContext ctx) {
  double screenWidth = MediaQuery.of(ctx).size.width;
  double screenHeight = MediaQuery.of(ctx).size.height;
  return sqrt(pow(screenWidth, 2) + pow(screenHeight, 2)) / 160.0;
  // RECUPERATION
  // int arrondi = calculateDiagonalInches().round();
}
