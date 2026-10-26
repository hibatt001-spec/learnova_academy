// Learnova Academy - Welcome screen (page 1) with animations
//
// Assets needed (pubspec.yaml):
//   flutter:
//     assets:
//       - assets/images/logo.png
//       - assets/images/girl.png
import 'package:flutter/material.dart';
import 'auth_view.dart';
import 'colors.dart';

/// Mets false si ton image girl.png contient deja une bulle.
const bool kShowLogoBubble = true;

class WelcomeView extends StatefulWidget {
  const WelcomeView({Key? key}) : super(key: key);

  @override
  State<WelcomeView> createState() => _WelcomeViewState();
}

class _WelcomeViewState extends State<WelcomeView>
    with TickerProviderStateMixin {
  // Animation d'entree (une seule fois)
  late final AnimationController _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..forward();

  // Animation en boucle (flottement, zoom lent, fleche)
  late final AnimationController _loopCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3200))
    ..repeat(reverse: true);

  late final Animation<double> _loop =
      CurvedAnimation(parent: _loopCtrl, curve: Curves.easeInOut);

  Animation<double> _a(double begin, double end,
          [Curve curve = Curves.easeOutCubic]) =>
      CurvedAnimation(
          parent: _intro, curve: Interval(begin, end, curve: curve));

  Widget _reveal(Animation<double> a, Widget child,
      {Offset from = const Offset(0, 0.25)}) {
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween<Offset>(begin: from, end: Offset.zero).animate(a),
        child: child,
      ),
    );
  }

  /// Appele par "Get Started" et "Skip".
  void _openAuth({required bool isLogin}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AuthView(isLogin: isLogin),
    ));
  }

  void _start() => _openAuth(isLogin: true);

  @override
  void dispose() {
    _intro.dispose();
    _loopCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kCream,
      body: SafeArea(
        child: Column(
          children: [
            // Skip
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 16, 0),
                child: FadeTransition(
                  opacity: _a(0.0, 0.3),
                  child: TextButton(
                    onPressed: _start,
                    child: const Text('Skip',
                        style: TextStyle(
                            color: kInk, fontWeight: FontWeight.w500)),
                  ),
                ),
              ),
            ),

            // Titre + sous-titre
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _reveal(
                      _a(0.05, 0.4),
                      const Text(
                        'Learnova\nAcademy',
                        style: TextStyle(
                            fontSize: 42,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            color: kInk),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _reveal(
                      _a(0.18, 0.5),
                      const Text.rich(
                        TextSpan(
                          style: TextStyle(
                              fontSize: 15, height: 1.45, color: kInk),
                          children: [
                            TextSpan(
                                text: 'A fun and personalized learning app '
                                    'that helps '),
                            TextSpan(
                                text: 'you',
                                style:
                                    TextStyle(fontWeight: FontWeight.w800)),
                            TextSpan(
                                text: ' build skills, confidence, '
                                    'and a brighter future.'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Card image
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 34, 28, 12),
                child: FadeTransition(
                  opacity: _a(0.25, 0.6),
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.9, end: 1.0)
                        .animate(_a(0.25, 0.7)),
                    child: _buildCard(),
                  ),
                ),
              ),
            ),

            // Dots
            FadeTransition(
              opacity: _a(0.5, 0.8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (i) {
                  final active = i == 0;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 9,
                    width: active ? 24 : 9,
                    decoration: BoxDecoration(
                      color: active ? kInk : kInk.withAlpha(50),
                      borderRadius: BorderRadius.circular(9),
                    ),
                  );
                }),
              ),
            ),

            // Bouton Get Started
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
              child: _reveal(
                _a(0.55, 0.95),
                Container(
                  width: 190,
                  height: 50,
                  child: Material(
                    color: kInk,
                    borderRadius: BorderRadius.circular(34),
                    elevation: 6,
                    shadowColor: kInk.withAlpha(120),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(34),
                      onTap: _start,
                      child: SizedBox(
                        height: 64,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            const Text('Get Started',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600)),
                            Positioned(
                            right: 26,
                            child: AnimatedBuilder(
                              animation: _loop,
                              builder: (_, child) => Transform.translate(
                                  offset: Offset(_loop.value * 6, 0),
                                  child: child),
                              child: const Icon(Icons.arrow_forward_rounded,
                                  color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Sign in
            FadeTransition(
              opacity: _a(0.7, 1.0),
              child: TextButton(
                onPressed: () => _openAuth(isLogin: true),
                child: const Text.rich(
                  TextSpan(
                    style: TextStyle(color: kInk, fontSize: 13),
                    children: [
                      TextSpan(text: 'Already have an account? '),
                      TextSpan(
                        text: 'Sign in',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            decoration: TextDecoration.underline),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _buildCard() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Image arrondie avec zoom lent
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                    color: kInk.withAlpha(30),
                    blurRadius: 24,
                    offset: const Offset(0, 12)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(color: const Color(0xFFF3E9E2)),
                  AnimatedBuilder(
                    animation: _loop,
                    builder: (_, child) => Transform.scale(
                        scale: 1.0 + _loop.value * 0.06, child: child),
                    child: Image.asset(
                      'assets/images/girl.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.bottomCenter,
                      errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.image_not_supported_outlined,
                              size: 60, color: Colors.grey)),
                    ),
                  ),
                  // degrade rose en bas
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: 70,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0xFFFFC9D6).withAlpha(0),
                            const Color(0xFFFFC9D6).withAlpha(110),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Cercles decoratifs flottants
        Positioned(
          right: -6,
          top: 86,
          child: _floating(
              phase: 1,
              child: _circle(18, const [Color(0xFFFFB74D), Color(0xFFFF8A65)])),
        ),
        Positioned(
          left: -14,
          top: 150,
          child: _floating(
              phase: -1,
              child: _circle(30, const [Color(0xFFFFB199), Color(0xFFFF8FA3)])),
        ),

        // Bulle avec logo (pop elastique puis flottement)
        if (kShowLogoBubble)
          Positioned(
            right: -10,
            top: -36,
            child: FadeTransition(
              opacity: _a(0.4, 0.6),
              child: ScaleTransition(
                scale: _a(0.4, 0.95, Curves.elasticOut),
                alignment: Alignment.bottomLeft,
                child: _floating(phase: 1, child: _bubble()),
              ),
            ),
          ),
      ],
    );
  }

  Widget _floating({required Widget child, double phase = 1}) {
    return AnimatedBuilder(
      animation: _loop,
      builder: (_, c) => Transform.translate(
          offset: Offset(0, (_loop.value - 0.5) * 12 * phase), child: c),
      child: child,
    );
  }

  Widget _circle(double size, List<Color> colors) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        boxShadow: [
          BoxShadow(
              color: colors.last.withAlpha(90),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
    );
  }

  Widget _bubble() {
    return SizedBox(
      width: 172,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // queue de la bulle
          Positioned(
            bottom: -6,
            left: 26,
            child: Transform.rotate(
              angle: 0.785,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
          
        ],
      ),
    );
  }
}