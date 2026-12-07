import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/data/data.dart';
import '../../core/theme/decor.dart';
import '../learning/lesson_view.dart';
import '../learning/path_view.dart';
import '../progress/progress_service.dart';
import '../../models/ui.dart';

class HomeTab extends StatelessWidget {
  final VoidCallback onSeeAll;
  const HomeTab({super.key, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    // Se met à jour quand le nom change (Mes informations) ET quand la
    // progression change (Firestore).
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, userSnap) => ListenableBuilder(
        listenable: ProgressService.instance,
        builder: (context, _) => _content(
            context, userSnap.data, ProgressService.instance.progress),
      ),
    );
  }

  Widget _content(BuildContext context, User? user, UserProgress p) {
    final first = (user?.displayName ?? '').trim().split(' ').first;
    final name = first.isEmpty ? 'Étudiant' : first;

    final todayDone = p.todayDone;
    final goalReached = todayDone >= kDailyGoal;
    final goalValue = goalReached ? 1.0 : todayDone / kDailyGoal;

    return ColoredBox(
      color: kCream,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          children: [
            Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Bonjour, $name 👋',
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: kInk)),
                      const SizedBox(height: 4),
                      Text("Prêt(e) à apprendre aujourd'hui ?",
                          style: TextStyle(color: kInk.withAlpha(170))),
                    ]),
              ),
              const Icon(Icons.notifications_rounded, color: kPrimary),
            ]),
            const SizedBox(height: 18),

            // Objectif du jour (réel)
            SoftCard(
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Ton objectif du jour',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: kInk)),
                        const SizedBox(height: 4),
                        Text(
                            goalReached
                                ? 'Objectif atteint ! 🎉'
                                : 'Compléter $kDailyGoal leçon',
                            style: const TextStyle(color: kPrimary)),
                        if (p.currentStreak > 0) ...[
                          const SizedBox(height: 4),
                          Text('🔥 ${p.currentStreak} jour(s) de suite',
                              style: TextStyle(
                                  fontSize: 12, color: kInk.withAlpha(170))),
                        ],
                      ]),
                ),
                Ring(value: goalValue, size: 72, stroke: 8),
              ]),
            ),
            const SizedBox(height: 14),

            // Professeur Liyo (image: assets/images/teacher.png)
            GestureDetector(
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const LessonView())),
              child: Container(
                height: 150,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: kButtonGradient,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(children: [
                  // Image du professeur (si elle manque: icône de secours)
                  SizedBox(
                    width: 130,
                    height: 150,
                    child: Image.asset(
                      'assets/images/teacher.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      cacheWidth: 400,
                      errorBuilder: (_, __, ___) => const Center(
                        child: CircleAvatar(
                          radius: 36,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.smart_toy_rounded,
                              size: 40, color: kPrimary),
                        ),
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(4, 16, 8, 16),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Ton professeur',
                                style: TextStyle(color: Colors.white70)),
                            Text('Liyo',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800)),
                            SizedBox(height: 4),
                            Text('On apprend ensemble !',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 13)),
                          ]),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                          color: Color(0xFF0E5C80), shape: BoxShape.circle),
                      child: const Icon(Icons.play_arrow_rounded,
                          color: Colors.white, size: 30),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 14),

            // Reprend là où l'étudiant s'est arrêté
            GradientButton(
              label: 'Continuer mon apprentissage',
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => PathView(subject: p.nextSubject))),
            ),
            const SizedBox(height: 24),

            // Mes matières
            Row(children: [
              const Expanded(
                child: Text('Mes matières',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: kInk)),
              ),
              TextButton(
                onPressed: onSeeAll,
                child: const Text('Tout voir →',
                    style: TextStyle(
                        color: kPrimary, fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: subjects.take(4).map((s) => _chip(context, s)).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(BuildContext context, Subject s) {
    return GestureDetector(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => PathView(subject: s))),
      child: SizedBox(
        width: 76,
        child: Column(children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: s.color.withAlpha(35),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(s.icon, color: s.color, size: 30),
          ),
          const SizedBox(height: 6),
          Text(s.short,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: kInk)),
        ]),
      ),
    );
  }
}
