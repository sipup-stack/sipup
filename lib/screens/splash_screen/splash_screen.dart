
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/common_components/app_logo/app_logo.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

class SipUpSplashScreen extends StatefulWidget {


  const SipUpSplashScreen({
    super.key,

  });

  @override
  State<SipUpSplashScreen> createState() =>
      _SipUpSplashScreenState();
}

class _SipUpSplashScreenState extends State<SipUpSplashScreen>
    with TickerProviderStateMixin {


  late AnimationController _mainController;
  late AnimationController _waveController;

  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<Offset> _taglineSlide;
  late Animation<double> _taglineFade;
  late Animation<double> _pillFade;
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();

    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _logoScale = Tween<double>(
      begin: 0.65,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(
          0.0, 0.45,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    _logoFade = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.0, 0.35),
    );

    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(
          0.35, 0.65,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    _taglineFade = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.35, 0.65),
    );

    _pillFade = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.50, 0.75),
    );

    _progress = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(
          0.0, 1.0,
          curve: Curves.easeInOut,
        ),
      ),
    );

    _mainController.forward();


    // Splash → saved session (role home) or Login. The animation runs at
    // least 3 s while the session is restored from the API.
    _openNextScreen();
  }

  Future<void> _openNextScreen() async {
    final results = await Future.wait<Object?>([
      SessionService.to.restore(),
      Future<void>.delayed(const Duration(seconds: 3)),
    ]);
    if (!mounted) return;
    final destination = results.first as AppDestination;
    Get.offAllNamed(destination.route, arguments: destination.arguments);
  }

  bool _logoPrecached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decode the logo before the first animation frame so it always shows.
    if (!_logoPrecached) {
      _logoPrecached = true;
      AppLogo.precache(context);
      Art.precache(context);
    }
  }

  @override
  void dispose() {
    _mainController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:ColorsPath.background,
      body: SafeArea(
        child: Stack(
          children: [

            // Background
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      ColorsPath.white,
                      ColorsPath.backgroundGradientEnd,
                    ],
                  ),
                ),
              ),
            ),

            // Bottom Animated Waves
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 125,
              child: AnimatedBuilder(
                animation: _waveController,
                builder: (context, child) {
                  return CustomPaint(
                    painter: WaterWavePainter(
                      animationValue: _waveController.value,
                    ),
                  );
                },
              ),
            ),

            // Main Content
            Column(
              children: [

                const Spacer(flex: 2),

                // Logo Animation
                AnimatedBuilder(
                  animation: _mainController,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _logoFade.value,
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: child,
                      ),
                    );
                  },
                  child: const AppLogo(width: 140, height: 140),
                ),

                const SizedBox(height: 20),

                // Tagline
                SlideTransition(
                  position: _taglineSlide,
                  child: FadeTransition(
                    opacity: _taglineFade,
                    child: const Text(
                      "INDIA'S #1 DRINKING WATER DELIVERY PLATFORM",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        color: ColorsPath.taglineText,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                // Book Pay Get Pure Water Pill
                FadeTransition(
                  opacity: _pillFade,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: ColorsPath.pillBackground,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: ColorsPath.pillBorder,
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 9,
                          color: ColorsPath.statusGreen,
                        ),
                        SizedBox(width: 9),
                        Text(
                          'Need Water! Place Order',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.3,
                            color: ColorsPath.pillText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottles and can slide up under the slogan.
                Expanded(
                  flex: 9,
                  child: SlideTransition(
                    position: _taglineSlide,
                    child: FadeTransition(
                      opacity: _taglineFade,
                      child: const Padding(padding: EdgeInsets.fromLTRB(24, 18, 24, 18), child: Floating(child: ArtImage(Art.hero))),
                    ),
                  ),
                ),

                // Progress Bar
                
AnimatedBuilder(
  animation: _progress,
  builder: (context, child) {
    return Container(
      width: 190,
      height: 6,
      decoration: BoxDecoration(
        color: ColorsPath.progressTrack,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          FractionallySizedBox(
            widthFactor: _progress.value,
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    ColorsPath.primaryBlue,
                    ColorsPath.aquaBlue,
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: ColorsPath.aquaBlue
                        .withValues(alpha:0.45),
                    blurRadius: 7,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  },
),

                const SizedBox(height: 19),

                // Hygiene Certification
                FadeTransition(
                  opacity: _pillFade,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.verified,
                        color: ColorsPath.verifiedBlue,
                        size: 14,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'SEALED WATER • VERIFIED SHOPS',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: ColorsPath.hygieneText,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                // Location and Version
                const Text(
                  'RAIPUR HUB • V1.0.0',
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 1.1,
                    color: ColorsPath.versionText,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Animated Water Wave Painter

class WaterWavePainter extends CustomPainter {
  final double animationValue;

  WaterWavePainter({
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {

    void drawWave({
      required double height,
      required double amplitude,
      required double phase,
      required Color color,
    }) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      final path = Path();

      path.moveTo(0, height);

    for (double x = 0; x <= size.width; x++) {
  final y = height +
      amplitude *
          math.sin(
            (x / size.width * 2 * math.pi) + phase,
          );

  path.lineTo(x, y);
}

      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
      path.close();

      canvas.drawPath(path, paint);
    }

    drawWave(
      height: 30,
      amplitude: 12,
      phase: animationValue * 2 * math.pi,
      color: ColorsPath.waveBack,
    );

    drawWave(
      height: 53,
      amplitude: 10,
      phase: animationValue * 2 * math.pi + 2,
      color: ColorsPath.waveMiddle.withValues(alpha: 0.85),
    );

    drawWave(
      height: 76,
      amplitude: 8,
      phase: animationValue * 2 * math.pi + 4,
      color: ColorsPath.waveFront,
    );
  }

  @override
  bool shouldRepaint(covariant WaterWavePainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
