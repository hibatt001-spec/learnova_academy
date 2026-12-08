// Widgets décoratifs partagés (vagues, feuilles, livres, boutons...)
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'colors.dart';

TextStyle handStyle(double size,
        {Color color = kInk, FontWeight weight = FontWeight.w700}) =>
    GoogleFonts.kalam(
        fontSize: size, color: color, fontWeight: weight, height: 1.2);

TextStyle scriptStyle(double size, {Color color = kPrimary}) =>
    GoogleFonts.caveat(
        fontSize: size, color: color, fontWeight: FontWeight.w600, height: 1.1);

// ---------------------------------------------------------------- Vagues
// RepaintBoundary: les vagues ne sont dessinées qu'une fois, elles ne sont
// plus repeintes quand le reste de l'écran s'anime ou défile.
class TopWave extends StatelessWidget {
  final double height;
  const TopWave({super.key, this.height = 200});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: SizedBox(
              height: height,
              width: double.infinity,
              child: const CustomPaint(painter: _TopPainter())),
        ),
      );
}

class _TopPainter extends CustomPainter {
  const _TopPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final back = Path()
      ..lineTo(s.width * 0.66, 0)
      ..cubicTo(s.width * 0.56, s.height * 0.30, s.width * 0.20,
          s.height * 0.30, 0, s.height * 0.92)
      ..close();
    canvas.drawPath(back, Paint()..color = const Color(0xFFCFEAF1));

    final front = Path()
      ..lineTo(s.width * 0.42, 0)
      ..cubicTo(s.width * 0.36, s.height * 0.28, s.width * 0.12,
          s.height * 0.36, 0, s.height * 0.68)
      ..close();
    canvas.drawPath(
      front,
      Paint()
        ..shader = const LinearGradient(
                colors: [Color(0xFF4FB3C2), Color(0xFF8AD3DB)])
            .createShader(Rect.fromLTWH(0, 0, s.width * 0.5, s.height)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BottomWave extends StatelessWidget {
  final double height;
  const BottomWave({super.key, this.height = 200});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: SizedBox(
              height: height,
              width: double.infinity,
              child: const CustomPaint(painter: _BottomPainter())),
        ),
      );
}

class _BottomPainter extends CustomPainter {
  const _BottomPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final back = Path()
      ..moveTo(0, s.height * 0.40)
      ..cubicTo(s.width * 0.30, s.height * 0.05, s.width * 0.60,
          s.height * 0.65, s.width, s.height * 0.18)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(back, Paint()..color = const Color(0xFFD6EEF3));

    final front = Path()
      ..moveTo(0, s.height * 0.72)
      ..cubicTo(s.width * 0.35, s.height * 0.45, s.width * 0.65,
          s.height * 0.95, s.width, s.height * 0.55)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(
      front,
      Paint()
        ..shader = const LinearGradient(
                colors: [Color(0xFFA9DEE5), Color(0xFF6CC3CF)])
            .createShader(Rect.fromLTWH(0, 0, s.width, s.height)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------- Feuilles
class Leaf extends StatelessWidget {
  final double size;
  final double angle;
  final Color color;
  const Leaf(this.size, this.angle, this.color, {super.key});

  @override
  Widget build(BuildContext context) => Transform.rotate(
      angle: angle, child: Icon(Icons.eco_rounded, size: size, color: color));
}

class LeafCluster extends StatelessWidget {
  final bool mirror;
  const LeafCluster({super.key, this.mirror = false});

  @override
  Widget build(BuildContext context) {
    final m = mirror ? -1.0 : 1.0;
    return IgnorePointer(
      child: SizedBox(
        width: 84,
        height: 110,
        child: Stack(children: [
          Positioned(left: 6, bottom: 0, child: Leaf(60, 0.3 * m, kTeal)),
          Positioned(
              left: 36,
              bottom: 30,
              child: Leaf(42, 0.9 * m, kPrimary.withAlpha(200))),
          Positioned(
              left: 0,
              bottom: 46,
              child: Leaf(34, -0.4 * m, const Color(0xFF7FD0D6))),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- Petits traits
class Sparks extends StatelessWidget {
  const Sparks({super.key});

  Widget _bar(double left, double top, double angle) => Positioned(
        left: left,
        top: top,
        child: Transform.rotate(
          angle: angle,
          child: Container(
            width: 3.5,
            height: 15,
            decoration: BoxDecoration(
                color: kPrimary, borderRadius: BorderRadius.circular(4)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 36,
        height: 34,
        child: Stack(children: [
          _bar(2, 14, -0.95),
          _bar(14, 2, -0.2),
          _bar(27, 9, 0.75),
        ]),
      );
}

class HandUnderline extends StatelessWidget {
  final double width;
  const HandUnderline({super.key, this.width = 240});

  @override
  Widget build(BuildContext context) => SizedBox(
      width: width,
      height: 12,
      child: const CustomPaint(painter: _UnderlinePainter()));
}

class _UnderlinePainter extends CustomPainter {
  const _UnderlinePainter();

  @override
  void paint(Canvas c, Size s) {
    final p = Path()
      ..moveTo(0, s.height * 0.7)
      ..quadraticBezierTo(s.width * 0.25, 0, s.width * 0.5, s.height * 0.55)
      ..quadraticBezierTo(s.width * 0.8, s.height, s.width, s.height * 0.2);
    c.drawPath(
        p,
        Paint()
          ..color = kTeal
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------- Logo
class BrandHeader extends StatelessWidget {
  final double logoHeight;
  const BrandHeader({super.key, this.logoHeight = 120});

  Widget _dash() => Container(width: 14, height: 1.6, color: kPrimary);

  @override
  Widget build(BuildContext context) {
    // Décode l'image à la bonne taille (au lieu de la taille d'origine):
    // moins de mémoire et affichage plus rapide.
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // multiply: fait disparaître le fond blanc du PNG sur le fond crème
        Image.asset(
          'assets/images/my_logo.png',
          height: logoHeight,
          cacheHeight: (logoHeight * dpr).round(),
          fit: BoxFit.contain,
          color: kCream,
          colorBlendMode: BlendMode.multiply,
          errorBuilder: (_, __, ___) => SizedBox(
              height: logoHeight,
              child: const Icon(Icons.school_rounded, size: 70, color: kPrimary)),
        ),
        Row(mainAxisSize: MainAxisSize.min, children: [
          _dash(),
          const SizedBox(width: 8),
          Text('Apprendre, explorer, grandir', style: scriptStyle(19)),
          const SizedBox(width: 8),
          _dash(),
        ]),
      ],
    );
  }
}

// ---------------------------------------------------------------- Bouton
class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final Widget? trailing;
  const GradientButton(
      {super.key,
      required this.label,
      required this.onTap,
      this.loading = false,
      this.trailing});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: (onTap == null && !loading) ? 0.6 : 1,
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          gradient: kButtonGradient,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
                color: kPrimary.withAlpha(90),
                blurRadius: 16,
                offset: const Offset(0, 8)),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: loading ? null : onTap,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white))
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(label,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(width: 10),
                      trailing ??
                          const Icon(Icons.arrow_forward_rounded,
                              color: Colors.white),
                    ]),
            ),
          ),
        ),
      ),
    );
  }
}
