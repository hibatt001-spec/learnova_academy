import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../features/auth/auth_view.dart';
import '../core/theme/colors.dart';
import '../core/theme/decor.dart';

class WelcomeView extends StatefulWidget {
  const WelcomeView({super.key});

  @override
  State<WelcomeView> createState() => _WelcomeViewState();
}

class _WelcomeViewState extends State<WelcomeView>
    with TickerProviderStateMixin {
  // Animation d'entrée (une seule fois)
  late final AnimationController _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..forward();

  // Animation en boucle (flottement, zoom lent, flèche)
  late final AnimationController _loopCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3200))
    ..repeat(reverse: true);

  late final Animation<double> _loop =
      CurvedAnimation(parent: _loopCtrl, curve: Curves.easeInOut);

  // ScaleTransition: seule la transformation change à chaque image,
  // le widget n'est pas reconstruit.
  late final Animation<double> _zoom =
      Tween<double>(begin: 1.0, end: 1.04).animate(_loop);
  late final Animation<Offset> _arrow =
      Tween<Offset>(begin: Offset.zero, end: const Offset(0.25, 0))
          .animate(_loop);

  Animation<double> _a(double begin, double end,
          [Curve curve = Curves.easeOutCubic]) =>
      CurvedAnimation(
          parent: _intro, curve: Interval(begin, end, curve: curve));

  Widget _reveal(Animation<double> a, Widget child) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero)
              .animate(a),
          child: child,
        ),
      );

  void _openAuth() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => const AuthView(isLogin: true),
    ));
  }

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
      body: Stack(
        children: [
          const Positioned(top: 0, left: 0, right: 0, child: TopWave(height: 210)),
          const Positioned(
              bottom: 0, left: 0, right: 0, child: BottomWave(height: 230)),
          const Positioned(left: -4, bottom: 34, child: LeafCluster()),
          const Positioned(
              right: -4, bottom: 34, child: LeafCluster(mirror: true)),
          SafeArea(
            child: LayoutBuilder(builder: (context, c) {
              // hauteur de l'image = ce qui reste de l'écran
              final imageH = math.max(300.0, c.maxHeight - 520);
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  children: [
                    const SizedBox(height: 6),
                    _reveal(_a(0.0, 0.35), const BrandHeader(logoHeight: 118)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 6, 28, 0),
                      child: _reveal(_a(0.15, 0.5), _titleBlock()),
                    ),
                    SizedBox(
                      height: imageH,
                      child: FadeTransition(
                          opacity: _a(0.3, 0.7), child: _imageArea()),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 44),
                      child: _reveal(
                        _a(0.55, 0.95),
                        GradientButton(
                          label: 'Get Started',
                          onTap: _openAuth,
                          trailing: SlideTransition(
                            position: _arrow,
                            child: const Icon(Icons.arrow_forward_rounded,
                                color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _dots(),
                    const SizedBox(height: 18),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _titleBlock() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Stack(children: [
            Text('Bienvenue sur', style: handStyle(30)),
            const Positioned(right: 30, top: 0, child: Sparks()),
          ]),
        ),
        Text('Learnova Academy', style: handStyle(34, color: kPrimary)),
        const HandUnderline(width: 250),
        const SizedBox(height: 10),
        const Text(
          "Une application d'apprentissage personnalisée qui t'aide à "
          'développer tes compétences, gagner en confiance et construire '
          'un avenir plus brillant.',
          style: TextStyle(fontSize: 15, height: 1.45, color: kInk),
        ),
      ],
    );
  }

  Widget _imageArea() {
    // Décodage à la taille de l'écran (et pas la taille d'origine du JPEG).
    final cacheW =
        (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context))
            .round();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          // RepaintBoundary: le masque dégradé n'est recalculé que quand
          // l'image change, pas à chaque image de l'animation.
          child: RepaintBoundary(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black,
                  Colors.black,
                  Colors.transparent
                ],
                stops: [0.0, 0.18, 0.82, 1.0],
              ).createShader(r),
              child: ScaleTransition(
                scale: _zoom,
                child: Image.asset(
                  'assets/images/girl1.jpeg',
                  cacheWidth: cacheW,
                  fit: BoxFit.cover,
                  alignment: Alignment.bottomCenter,
                  errorBuilder: (_, __, ___) => const Center(
                      child: Icon(Icons.image_not_supported_outlined,
                          size: 60, color: Colors.grey)),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dots() => FadeTransition(
        opacity: _a(0.5, 0.8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(4, (i) {
            final active = i == 0;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              height: 9,
              width: active ? 26 : 9,
              decoration: BoxDecoration(
                color: active ? kPrimary : Colors.white.withAlpha(200),
                borderRadius: BorderRadius.circular(9),
              ),
            );
          }),
        ),
      );
}
