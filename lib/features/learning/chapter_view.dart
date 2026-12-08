// Séances d'un chapitre : l'état (terminé / en cours / verrouillé) vient de la
// progression Firestore. Toucher une séance ouvre la leçon (vidéo pour la SVT).
import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/data/data.dart';
import '../progress/progress_service.dart';
import 'exercises_view.dart';
import 'lesson_view.dart';

class ChapterView extends StatelessWidget {
  final Subject subject;
  final int chapter;

  const ChapterView({super.key, required this.subject, required this.chapter});

  bool get _isSvt => subject.id == kSvtId;

  @override
  Widget build(BuildContext context) {
    final sizes = chapterSizesFor(subject.id);
    final start = sizes.take(chapter).fold(0, (a, b) => a + b);
    final size = sizes[chapter];
    final title =
        _isSvt ? kSvtChapters[chapter].title : 'Chapitre ${chapter + 1}';

    return Scaffold(
      backgroundColor: kCream,
      appBar: AppBar(
        backgroundColor: kCream,
        foregroundColor: kInk,
        elevation: 0,
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: ListenableBuilder(
        listenable: ProgressService.instance,
        builder: (context, _) {
          final done = ProgressService.instance.progress.seancesFor(subject.id);
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: size,
            itemBuilder: (context, index) {
              final global = start + index;
              final state = global < done ? 0 : (global == done ? 1 : 2);
              return _tile(context, global, index, state);
            },
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, int global, int index, int state) {
    final svt = _isSvt ? svtSeanceAt(global) : null;
    final color = state == 0
        ? const Color(0xFF2EB872)
        : state == 1
            ? kPrimary
            : const Color(0xFF9AA9B5);
    final icon = state == 0
        ? Icons.check_circle_rounded
        : state == 1
            ? Icons.play_circle_fill_rounded
            : Icons.lock_rounded;
    final title = svt != null ? '${svt.id} · ${svt.title}' : 'Séance ${global + 1}';
    final subtitle = svt != null
        ? (svt.evaluation ? 'Évaluation' : 'Vidéo')
        : subject.name;

    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: Icon(icon, color: color, size: 30),
        title: Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.w700, fontSize: 14, color: kInk)),
        subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: color)),
        onTap: () {
          if (state == 2) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Terminez la séance précédente pour la débloquer.')));
            return;
          }
          final Widget page;
          if (svt != null) {
            page = LessonView(
                subjectId: subject.id, stepIndex: global, seanceId: svt.id);
          } else if (isQuizSeance(global)) {
            page = ExercisesView(subjectId: subject.id, stepIndex: global);
          } else {
            page = LessonView(subjectId: subject.id, stepIndex: global);
          }
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
        },
      ),
    );
  }
}
