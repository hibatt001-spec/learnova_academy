// Petits widgets partagés par tous les écrans de l'application
import 'package:flutter/material.dart';

import '../core/theme/colors.dart';

/// Carte blanche avec ombre douce.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final double radius;
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.color = Colors.white,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
              color: kPrimary.withAlpha(28),
              blurRadius: 16,
              offset: const Offset(0, 5)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Cercle de progression (0.0 -> 1.0).
class Ring extends StatelessWidget {
  final double value;
  final double size;
  final double stroke;
  final Widget? center;
  const Ring({
    super.key,
    required this.value,
    this.size = 70,
    this.stroke = 8,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: value,
              strokeWidth: stroke,
              backgroundColor: kSoft,
              valueColor: const AlwaysStoppedAnimation(kTeal),
              strokeCap: StrokeCap.round,
            ),
            Center(
              child: center ??
                  Text('${(value * 100).round()}%',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: kInk)),
            ),
          ],
        ),
      ),
    );
  }
}

/// En-tête d'écran: titre + (sous-titre) + cloche.
class ScreenHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool bell;
  const ScreenHeader(
      {super.key, required this.title, this.subtitle, this.bell = true});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(subtitle!,
                    style: TextStyle(color: kInk.withAlpha(170), fontSize: 13)),
              ),
          ]),
        ),
        if (bell)
          const Icon(Icons.notifications_rounded, color: kPrimary, size: 26),
      ]),
    );
  }
}

/// Barre du haut pour les écrans secondaires: flèche retour + titre + compteur.
class SubHeader extends StatelessWidget {
  final String title;
  final String? trailing;
  final String? subtitle;
  const SubHeader({super.key, required this.title, this.trailing, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 4),
      child: Row(children: [
        IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: kInk),
          onPressed: () => Navigator.maybePop(context),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800, color: kInk)),
            if (subtitle != null)
              Text(subtitle!,
                  style: TextStyle(color: kInk.withAlpha(150), fontSize: 12)),
          ]),
        ),
        if (trailing != null)
          Text(trailing!,
              style: const TextStyle(
                  color: kPrimary, fontWeight: FontWeight.w700, fontSize: 15)),
      ]),
    );
  }
}
