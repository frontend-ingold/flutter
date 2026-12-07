import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/fx.dart';
import '../core/ads_service.dart';
import '../core/cloud_service.dart';
import '../core/palette.dart';
import '../core/purchase_service.dart';
import '../widgets/pawn.dart';
import 'app_shell.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..forward();

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    // Audio loads in the background: it must never block startup.
    unawaited(Fx.init());
    // Store connection is also non-blocking; Pro status loads from storage.
    final loaded = appState.load();
    unawaited(loaded.then((_) {
      purchases.init();
      CloudService.start();
      AdsService.start();
    }));
    await Future.wait([
      loaded,
      Future<void>.delayed(const Duration(milliseconds: 2900)),
    ]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => appState.loggedIn ? const AppShell() : const LoginScreen(),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _slice(double a, double b) =>
      ((_c.value - a) / (b - a)).clamp(0.0, 1.0).toDouble();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -.25),
            radius: 1.15,
            colors: [Color(0xFF3B2A7A), Color(0xFF181034), Color(0xFF0A0719)],
            stops: [0, .6, 1],
          ),
        ),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final title = Curves.easeOutBack.transform(_slice(.45, .8));
            final sub = Curves.easeOut.transform(_slice(.65, .95));
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 240,
                  height: 200,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Four pawns pop in around a die.
                      for (var i = 0; i < 4; i++) _popPawn(i),
                      Transform.scale(
                        scale: Curves.elasticOut.transform(_slice(0, .45)),
                        child: Transform.rotate(
                          angle: (1 - _slice(0, .5)) * pi,
                          child: const _BigDie(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Opacity(
                  opacity: title.clamp(0.0, 1.0).toDouble(),
                  child: Transform.translate(
                    offset: Offset(0, (1 - title) * 30),
                    child: ShaderMask(
                      shaderCallback: (r) => const LinearGradient(
                        colors: [Color(0xFFFFE082), Color(0xFFFF8A65)],
                      ).createShader(r),
                      child: const Text(
                        'LUDO & SNAKES',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Opacity(
                  opacity: sub,
                  child: const Text('Roll. Race. Win.',
                      style: TextStyle(
                          fontSize: 16, letterSpacing: 3, color: Colors.white70)),
                ),
                const SizedBox(height: 56),
                SizedBox(
                  width: 180,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: _c.value,
                      minHeight: 8,
                      backgroundColor: Colors.white12,
                      color: const Color(0xFFFFB74D),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('Loading…', style: TextStyle(color: Colors.white38)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _popPawn(int i) {
    const spots = [Offset(-80, -50), Offset(80, -50), Offset(80, 55), Offset(-80, 55)];
    final t = Curves.elasticOut.transform(_slice(.2 + i * .08, .55 + i * .08));
    return Transform.translate(
      offset: spots[i],
      child: Transform.scale(
        scale: t,
        child: Pawn(colorId: i, width: 46, height: 56),
      ),
    );
  }
}

class _BigDie extends StatelessWidget {
  const _BigDie();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Colors.white, Color(0xFFD9D3EA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: playerColors[2], width: 4),
        boxShadow: [
          BoxShadow(
              color: playerColors[2].withValues(alpha: .6),
              blurRadius: 30,
              spreadRadius: 2),
        ],
      ),
      child: GridView.count(
        crossAxisCount: 3,
        padding: const EdgeInsets.all(14),
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < 9; i++)
            if ([0, 2, 4, 6, 8].contains(i))
              Center(
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: Color(0xFF222222)),
                ),
              )
            else
              const SizedBox.shrink(),
        ],
      ),
    );
  }
}
