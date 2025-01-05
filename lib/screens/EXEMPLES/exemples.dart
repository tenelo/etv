import 'package:etv/config/config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

class DifferentLoadersExample extends StatefulWidget {
  @override
  State<DifferentLoadersExample> createState() =>
      _DifferentLoadersExampleState();
}

class _DifferentLoadersExampleState extends State<DifferentLoadersExample>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fontSizeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: 1),
    )..forward();

    _fontSizeAnimation = Tween<double>(begin: 20.0, end: 60.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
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
            SpinKitFadingCube(
              color: Config.colors.couleurSecondaireA,
              size: 70.0,
            ),
            SizedBox(height: 60),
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
