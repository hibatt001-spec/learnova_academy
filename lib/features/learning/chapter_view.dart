// Parcours d'une matière : 5 chapitres (chacun contient 10 séances).
// L'état vient de la progression Firestore de l'utilisateur.
import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/data/data.dart';
import '../progress/progress_service.dart';
import '../../models/ui.dart';

class PathView extends StatelessWidget {
  final Subject subject;
  const PathView({super.key, required this.subject});

  /// 0 = terminé, 1 = en cours, 2 = verrouillé
  static int _stateOf(int i, int done) => i < done ? 0 : (i == done ? 1 : 2);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE3F3FA), Color(0xFFD8F0E2)],
          ),
        ),
        child: SafeArea(
          child: Stack(children: [
            // décor
            const Positioned(
                right: 16,
                top: 90,
                child: Icon(Icons.cloud_rounded, color: Colors.white, size: 70)),
            Positioned(
                left: 8,
                bottom: 20,
                child: Icon(Icons.park_rounded,
                    color: const Color(0xFF4CAF7A).withAlpha(170), size: 90)),
            Positioned(
                right: 6,
                bottom: 60,
                child: Icon(Icons.park_rounded,
                    color: const Color(0xFF3E9E6B).withAlpha(150), size: 64)),
            ListenableBuilder(
              listenable: ProgressService.instance,
              builder: (context, _) {
                final seances = ProgressService.instance.progress
                    .seancesFor(subject.id);
                final done = seances ~/ kSeancesPerChapter;
                return Column(children: [
                  SubHeader(
                      title: subject.name,
                      subtitle: '$seances / $kTotalSeances séances'),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                      children: [
                        for (var i = 0; i < kChapters; i++) ...[
                          _node(context, i, _stateOf(i, done), seances),
                          if (i < kChapters - 1)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 6),
                                child: Icon(Icons.more_vert_rounded,
                                    color: Colors.white, size: 30),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ]);
              },
            ),
          ]),
        ),
      ),
    );
  }

  Widget _node(BuildContext context, int i, int state, int seances) {
    final isDone = state == 0;
    final isCurrent = state == 1;
    final color = isDone
        ? const Color(0xFF2EB872)
        : isCurrent
            ? kPrimary
            : const Color(0xFF9AA9B5);
    final icon = isDone
        ? Icons.check_rounded
        : isCurrent
            ? Icons.menu_book_rounded
            : Icons.lock_rounded;
    final inChapter =
        (seances - i * kSeancesPerChapter).clamp(0, kSeancesPerChapter);
    final label = isDone
        ? 'Terminé • $kSeancesPerChapter/$kSeancesPerChapter séances'
        : isCurrent
            ? '$inChapter/$kSeancesPerChapter séances'
            : 'Verrouillé';

    return Align(
      alignment: i.isEven ? const Alignment(-0.6, 0) : const Alignment(0.7, 0),
      child: GestureDetector(
        onTap: () {
          if (state == 2) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Terminez le chapitre précédent pour le débloquer.')));
            return;
          }
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ChapterView(subject: subject, chapter: i)));
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(235),
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              BoxShadow(
                  color: kInk.withAlpha(25),
                  blurRadius: 12,
                  offset: const Offset(0, 5)),
            ],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(
                radius: 24,
                backgroundColor: color,
                child: Icon(icon, color: Colors.white)),
            const SizedBox(width: 12),
            Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Chapitre ${i + 1}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: kInk)),
                  Text(label, style: TextStyle(fontSize: 12, color: color)),
                ]),
          ]),
        ),
      ),
    );
  }
}

/// Displays the sessions belonging to a chapter.
class ChapterView extends StatelessWidget {
  final Subject subject;
  final int chapter;

  const ChapterView({super.key, required this.subject, required this.chapter});

  @override
  Widget build(BuildContext context) {
    final firstSession = chapter * kSeancesPerChapter + 1;
    final lastSession = firstSession + kSeancesPerChapter - 1;

    return Scaffold(
      appBar: AppBar(title: Text('Chapitre ${chapter + 1}')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: kSeancesPerChapter,
        itemBuilder: (context, index) {
          final session = firstSession + index;
          return ListTile(
            leading: const Icon(Icons.menu_book_rounded),
            title: Text('Séance $session'),
            subtitle: Text(subject.name),
          );
        },
      ),
    );
  }
}