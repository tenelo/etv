import 'dart:isolate';
import 'dart:math';

import 'package:etv/bloc/bloc.dart';
import 'package:etv/config/config.dart';
import 'package:etv/firebase_options.dart';
import 'package:etv/models/mesfonctions.dart';
import 'package:etv/screens/home.dart';
import 'package:etv/screens/petitsEcrans/home2.dart';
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

User? user;

int? tailleEcran;
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Configurer le logger d'erreurs global
  FlutterError.onError = (FlutterErrorDetails details) {};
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

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late ReceivePort receivePort;
  @override
  void initState() {
    super.initState();
    // Lancer la fonction en arrière-plan
    // Lancer la tâche lourde dans un Isolate
    _runIsolateTask();
  }

  Future<void> _runIsolateTask() async {
    receivePort = ReceivePort();
    try {
      await Isolate.spawn(_backgroundTask, receivePort.sendPort);
    } catch (e) {}
  }

  @override
  void dispose() {
    // Fermer le ReceivePort pour éviter des fuites de ressources
    receivePort.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    tailleEcran = calculeTailleEcran(context).round();
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;
    print(" §§§§ TAILLE sans arrondi ${calculeTailleEcran(context)} §§§§ ");
    print(" §§§§ TAILLE ECRAN $tailleEcran §§§§ ");
    print(" §§§§ screenWidth $screenWidth §§§§ ");
    print(" §§§§ screenHeight $screenHeight §§§§ ");
    return BlocProvider(
      create: (context) => BlocCompteur(),
      child: MaterialApp(
        title: 'ETV',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme:
              ColorScheme.fromSeed(seedColor: Config.colors.couleurSecondaireA),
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
        MaterialPageRoute(builder: (context) => Home()),
      );
    } else {
      //petits écrans , moins de 6 pouces

      Navigator.of(ctx).pushReplacement(
        MaterialPageRoute(
            builder: (context) => Home2(
                  tailleEcran: tailleEcran!,
                )),
      );
    }
  } else {
    // Si les termes ne sont pas acceptés, naviguez vers la page des termes d'utilisation
    Navigator.of(ctx).pushReplacement(
      MaterialPageRoute(
          builder: (context) => const AccepterTermesDutilisations()),
    );
  }
}

// Fonction exécutée dans un Isolate
void _backgroundTask(SendPort sendPort) async {
  // sendPort.send('Traitement en arrière-plan commencé');
  try {
    // Votre logique de traitement
    await processPlacesTemporaires();
    // sendPort.send('Traitement terminé avec succès');
  } catch (e) {
    //sendPort.send('Erreur');
  }
}

double calculeTailleEcran(BuildContext ctx) {
  double screenWidth = MediaQuery.of(ctx).size.width;
  double screenHeight = MediaQuery.of(ctx).size.height;
  return sqrt(pow(screenWidth, 2) + pow(screenHeight, 2)) / 160.0;
  // RECUPERATION
  // int arrondi = calculateDiagonalInches().round();
}

//////////////////

/*
class MainPage extends StatefulWidget {
  @override
  _MainPageState createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _currentIndex = 0;
  String? userId;
  // Liste des pages à afficher
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      Home(),
      MesTickets(
        idUtilisateur: '',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
        backgroundColor: Config.colors.couleurPrimaireA,
        label: Row(
          children: [
            // Icône Home
            Padding(
              padding: const EdgeInsets.all(18.0),
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _currentIndex = 0; // Navigue vers Home
                  });
                },
                child: Icon(
                  Icons.home_outlined,
                  color: _currentIndex == 0
                      ? Config.colors.couleurSecondaireA // Couleur active
                      : const Color.fromARGB(
                          190, 255, 255, 255), // Couleur inactive
                ),
              ),
            ),
            const SizedBox(
              height: 20,
              child: VerticalDivider(
                color: Colors.white60,
                thickness: 2,
                width: 10,
              ),
            ),
            // Icône MesTickets
            Padding(
              padding: const EdgeInsets.all(18.0),
              child: GestureDetector(
                onTap: () {
                  if (FirebaseAuth.instance.currentUser != null) {
                    user = FirebaseAuth.instance.currentUser;
                    setState(() {
                      userId = user.toString();
                      print("  %%%% $userId %%%%  ");
                      _currentIndex = 1; // Navigue vers MesTickets
                    });
                  } else {
                    print("object");
                  }
                },
                child: Icon(
                  Icons.receipt_outlined,
                  color: _currentIndex == 1
                      ? Config.colors.couleurSecondaireA // Couleur active
                      : const Color.fromARGB(
                          190, 255, 255, 255), // Couleur inactive
                ),
              ),
            ),
            const SizedBox(
              height: 20,
              child: VerticalDivider(
                color: Colors.white60,
                thickness: 2,
                width: 10,
              ),
            ),
            // Icône InfoPage
            Padding(
              padding: const EdgeInsets.all(18.0),
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _currentIndex = 2; // Navigue vers InfoPage
                  });
                },
                child: Icon(
                  Icons.info_outline,
                  color: _currentIndex == 2
                      ? Config.colors.couleurSecondaireA // Couleur active
                      : const Color.fromARGB(
                          190, 255, 255, 255), // Couleur inactive
                ),
              ),
            ),
            const SizedBox(
              height: 20,
              child: VerticalDivider(
                color: Colors.white60,
                thickness: 2,
                width: 10,
              ),
            ),
            // Icône InfoPage
            Padding(
              padding: const EdgeInsets.all(18.0),
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _currentIndex = 3; // Navigue vers InfoPage
                  });
                },
                child: Icon(
                  Icons.person_outlined,
                  color: _currentIndex == 3
                      ? Config.colors.couleurSecondaireA // Couleur active
                      : const Color.fromARGB(
                          190, 255, 255, 255), // Couleur inactive
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
*/