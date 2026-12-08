import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/data/data.dart';
import 'exercises_view.dart';
import 'seance_video.dart';
import '../liyo/liyo_view.dart';
import '../progress/progress_service.dart';
import '../../models/ui.dart';

class LessonView extends StatefulWidget {
  /// Si subjectId ET stepIndex (index de séance 0..49) sont fournis,
  /// "Terminer" valide la séance dans
  /// la progression Firestore. Sinon (ex. ouverture depuis la carte "Liyo"),
  /// c'est un mode libre (maths par défaut).
  final String? subjectId;
  final int? stepIndex;

  /// Identifiant de séance du serveur (ex: "1.1"). Si fourni, la leçon
  /// affiche la vidéo de cette séance au lieu de la maquette.
  final String? seanceId;
  const LessonView(
      {super.key, this.subjectId, this.stepIndex, this.seanceId});

  @override
  State<LessonView> createState() => _LessonViewState();
}

class _LessonViewState extends State<LessonView> {
  int _tab = 0;
  bool _playing = false;
  double _pos = 0.35;
  bool _finished = false;

  // Temps passé sur la leçon (ajouté au "Temps d'étude").
  final Stopwatch _watch = Stopwatch()..start();

  static const _tabs = ['Explication', 'Exemples', 'Résumé'];

  bool get _tracked => widget.subjectId != null && widget.stepIndex != null;
  int get _step => widget.stepIndex ?? 1;
  bool get _video => widget.seanceId != null;

  late final Lesson _lesson =
      contentFor(widget.subjectId ?? 'maths').lessonFor(_step);

  @override
  void dispose() {
    _watch.stop();
    super.dispose();
  }

  void _go(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  void _next() {
    if (!_tracked) {
      _go(ExercisesView(subjectId: widget.subjectId));
      return;
    }
    if (_finished) return; // évite le double appui
    _finished = true;
    ProgressService.instance.completeStep(
      subjectId: widget.subjectId!,
      stepIndex: widget.stepIndex!,
      isQuiz: false,
      studySeconds: _watch.elapsed.inSeconds,
    );
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Séance terminée ! 🎉')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final pos = _tracked ? seancePos(widget.subjectId!, _step) : null;
    final progress = pos == null ? 1.0 : (pos.index + 1) / pos.size;
    return Scaffold(
      backgroundColor: kCream,
      body: SafeArea(
        child: Column(children: [
          SubHeader(
              title: _video
                  ? (svtSeanceAt(_step)?.title ?? _lesson.title)
                  : _lesson.title,
              trailing: pos == null ? null : '${pos.index + 1}/${pos.size}'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: kSoft,
                valueColor: const AlwaysStoppedAnimation(kTeal),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              children: [
                if (_video)
                  SeanceVideo(
                      key: ValueKey(widget.seanceId),
                      seanceId: widget.seanceId!)
                else ...[
                // Tableau noir (emplacement de la vidéo)
                Container(
                  height: 190,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F5B63),
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: const Color(0xFFB98A5B), width: 4),
                  ),
                  child: Stack(children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 70),
                        child: Text(_lesson.board,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                height: 1.5,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const Positioned(
                      left: 14,
                      bottom: 14,
                      child: CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.smart_toy_rounded,
                            size: 34, color: kPrimary),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 8),

                // Lecteur (maquette)
                Row(children: [
                  const Text('04:32',
                      style: TextStyle(fontSize: 12, color: kInk)),
                  Expanded(
                    child: Slider(
                      value: _pos,
                      activeColor: kPrimary,
                      inactiveColor: kSoft,
                      onChanged: (v) => setState(() => _pos = v),
                    ),
                  ),
                  const Text('12:45',
                      style: TextStyle(fontSize: 12, color: kInk)),
                  IconButton(
                    icon: Icon(
                        _playing
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_fill_rounded,
                        color: kPrimary,
                        size: 36),
                    onPressed: () => setState(() => _playing = !_playing),
                  ),
                ]),

                // Onglets
                Row(
                  children: List.generate(_tabs.length, (i) {
                    final sel = i == _tab;
                    return Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _tab = i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            border: Border(
                                bottom: BorderSide(
                                    color: sel ? kPrimary : kSoft, width: 2.5)),
                          ),
                          child: Text(_tabs[i],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: sel ? kPrimary : kInk.withAlpha(150))),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                SoftCard(
                  child: Text(_lesson.contents[_tab],
                      style: const TextStyle(
                          height: 1.5, fontSize: 14, color: kInk)),
                ),
                ],
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: FilledButton.tonal(
                      style: FilledButton.styleFrom(
                          backgroundColor: kSoft, foregroundColor: kPrimary),
                      onPressed: () => _go(_LiyoPage(seanceId: widget.seanceId)),
                      child: const Text('Poser une question'),
                    ),
                  ),
                  if (!_video) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonal(
                        style: FilledButton.styleFrom(
                            backgroundColor: kSoft, foregroundColor: kPrimary),
                        // Entraînement libre (ne valide pas l'étape)
                        onPressed: () =>
                            _go(ExercisesView(subjectId: widget.subjectId)),
                        child: const Text('Faire un exercice'),
                      ),
                    ),
                  ],
                ]),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: Row(children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: kInk,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20))),
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Précédent'),
              ),
              const Spacer(),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: kPrimary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20))),
                onPressed: _next,
                icon: Text(_tracked ? 'Terminer' : 'Suivant'),
                label: Icon(
                    _tracked
                        ? Icons.check_rounded
                        : Icons.arrow_forward_rounded,
                    size: 18),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Liyo AI ouvert en plein écran depuis une leçon.
class _LiyoPage extends StatelessWidget {
  final String? seanceId;
  const _LiyoPage({this.seanceId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kCream,
      appBar: AppBar(
        backgroundColor: kCream,
        elevation: 0,
        foregroundColor: kInk,
        title: const Text('Liyo AI',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: LiyoView(showHeader: false, seanceId: seanceId),
    );
  }
}