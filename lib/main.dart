import 'dart:math';
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:etv/authentification/connection.dart';
import 'package:etv/screens/home.dart';
import 'package:etv/bloc/bloc.dart';
import 'package:etv/config/config.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:etv/firebase_options.dart';
import 'package:etv/mes_services/auth_service.dart';
import 'package:etv/mes_services/fcm_service.dart';
import 'package:etv/mes_services/mesFonctions.dart';
import 'package:etv/screens/termesDutilisation.dart';
import 'package:shared_preferences/shared_preferences.dart';

final GlobalKey<NavigatorState> navigatorKeyClient =
    GlobalKey<NavigatorState>();
final c = Config.colors;
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FcmService.initialiser();
  await Config.chargerTheme();

  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => BlocCompteur(),
      child: MaterialApp(
        title: 'ETV',
        navigatorKey: navigatorKeyClient,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: c.rougeBordeau),
          useMaterial3: true,
        ),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('fr', '')],
        navigatorObservers: [
          routeObserver,
          CustomNavigatorObserver(onPageChange: () {}),
        ],
        // ── Calcul taille écran au démarrage ────────────────────────────
        builder: (context, child) {
          final size = MediaQuery.of(context).size;
          final dpr = MediaQuery.of(context).devicePixelRatio;
          final ppi = dpr * 160;
          final double wPhysique = size.width * dpr;
          final double hPhysique = size.height * dpr;
          final double diagonaleInches =
              sqrt(wPhysique * wPhysique + hPhysique * hPhysique) / ppi;
          petitEcran = diagonaleInches <= 5.5; // ← seuil 5.5 pouces
          return child!;
        },
        home: const MonSplashScreen(),
      ),
    );
  }
}

final RouteObserver<PageRoute> routeObserver = RouteObserver<PageRoute>();

class CustomNavigatorObserver extends NavigatorObserver {
  final VoidCallback onPageChange;
  CustomNavigatorObserver({required this.onPageChange});

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    onPageChange();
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
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..forward();
    _fontSizeAnimation = Tween<double>(
      begin: 20.0,
      end: 60.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _navigateBasedOnTermsAcceptance();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _navigateBasedOnTermsAcceptance() async {
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) _checkTermsAcceptance(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;
    final logoFontSize = (screenWidth * 0.13).clamp(32.0, 60.0);

    return Scaffold(
      backgroundColor: c.ecranDeChargement,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _fontSizeAnimation,
              builder: (context, child) {
                return Text(
                  'ETV',
                  style: TextStyle(
                    wordSpacing: isSmallScreen ? 8.0 : 15.0,
                    letterSpacing: isSmallScreen ? 2.5 : 5.0,
                    fontSize: isSmallScreen
                        ? logoFontSize * 0.9
                        : _fontSizeAnimation.value,
                    fontFamily: 'Playfair Display',
                    color: c.couleurSecondaireA,
                  ),
                );
              },
            ),
            SizedBox(height: isSmallScreen ? 24 : 40),
            SpinKitSpinningLines(
              itemCount: 5,
              lineWidth: 4,
              color: c.couleurSecondaireA,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Navigation après splash ────────────────────────────────────────────────────
Future<void> _checkTermsAcceptance(BuildContext ctx) async {
  final prefs = await SharedPreferences.getInstance();
  final termsAccepted = prefs.getBool('termesAccepté') ?? false;

  if (!termsAccepted) {
    if (ctx.mounted) {
      Navigator.of(ctx).pushReplacement(
        MaterialPageRoute(builder: (_) => const AccepterTermesDutilisations()),
      );
    }
    return;
  }

  // Priorité au token Laravel : s'il est présent, l'utilisateur est
  // connecté, quel que soit l'état de la session Firebase (en cours de
  // migration) — voir AuthService.
  await AuthService.chargerDepuisStorage();
  if (AuthService.estConnecte()) {
    if (ctx.mounted) {
      Navigator.of(
        ctx,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const Home()));
    }
    return;
  }

  // Repli : pas de token (utilisateur pas encore migré sur le login
  // Laravel) — ancien comportement basé sur la session Firebase, inchangé.
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    if (ctx.mounted) {
      Navigator.of(
        ctx,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const Home()));
    }
    return;
  }

  // Session Firebase active — vérifier que le PIN local est présent
  const storage = FlutterSecureStorage();
  final pin = await storage.read(key: 'user_pin');

  if (pin == null) {
    // Ancien utilisateur sans PIN (avant mise à jour) → déconnexion propre
    await FirebaseAuth.instance.signOut();
    if (ctx.mounted) {
      Navigator.of(
        ctx,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const Login()));
    }
    return;
  }

  // Session Firebase active + PIN présent → Home directement, sans code secret
  if (ctx.mounted) {
    Navigator.of(
      ctx,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const Home()));
  }
}
