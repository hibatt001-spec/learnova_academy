import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/data/data.dart';
import '../../core/theme/decor.dart';
import '../progress/progress_service.dart';
import '../../models/ui.dart';

class ExercisesView extends StatefulWidget {
  /// Matière dont on prend les questions (maths par défaut en mode libre).
  /// Si subjectId ET stepIndex sont fournis et que l'étudiant réussit,
  /// l'étape est validée dans Firestore. Sinon c'est un entraînement libre.
  final String? subjectId;
  final int? stepIndex;
  const ExercisesView({super.key, this.subjectId, this.stepIndex});

  @override
  State<ExercisesView> createState() => _ExercisesViewState();
}

class _ExercisesViewState extends State<ExercisesView> {
  int _i = 0;
  int? _selected;
  int _score = 0;
  bool _finishing = false;
  final Stopwatch _watch = Stopwatch()..start();

  bool get _answered => _selected != null;
  bool get _tracked => widget.subjectId != null && widget.stepIndex != null;
  int get _step => widget.stepIndex ?? 0;

  late final List<Question> _questions =
      contentFor(widget.subjectId ?? 'maths').questionsFor(_step);

  bool get _isLast => _i == _questions.length - 1;

  @override
  void dispose() {
    _watch.stop();
    super.dispose();
  }

  void _choose(int index) {
    if (_answered) return;
    setState(() {
      _selected = index;
      if (index == _questions[_i].correct) _score++;
    });
  }

  Future<void> _next() async {
    if (!_isLast) {
      setState(() {
        _i++;
        _selected = null;
      });
      return;
    }
    if (_finishing) return;
    _finishing = true;

    final total = _questions.length;
    final needed = (total * kQuizPassRatio).ceil();
    final passed = _score >= needed;

    if (_tracked && passed) {
      ProgressService.instance.completeStep(
        subjectId: widget.subjectId!,
        stepIndex: widget.stepIndex!,
        isQuiz: true,
        studySeconds: _watch.elapsed.inSeconds,
      );
    }

    final String message;
    if (!passed) {
      message = 'Ton score : $_score / $total\n'
          'Il faut au moins $needed bonnes réponses pour valider cette '
          'séance. Réessaie !';
    } else if (_tracked) {
      message = 'Ton score : $_score / $total\nSéance validée ✅';
    } else {
      message = 'Ton score : $_score / $total';
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(passed ? 'Bravo 🎉' : 'Presque !'),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Fermer')),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final title = _tracked
        ? 'Quiz • Chapitre ${_step ~/ kSeancesPerChapter + 1}'
        : 'Exercices';

    if (_questions.isEmpty) {
      return Scaffold(
        backgroundColor: kCream,
        body: SafeArea(
          child: Column(children: [
            SubHeader(title: title),
            const Expanded(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                      'Les questions de cette matière arrivent bientôt.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: kInk, fontSize: 16)),
                ),
              ),
            ),
          ]),
        ),
      );
    }

    final q = _questions[_i];
    final correct = _selected == q.correct;

    return Scaffold(
      backgroundColor: kCream,
      body: SafeArea(
        child: Column(children: [
          SubHeader(title: title, trailing: '${_i + 1}/${_questions.length}'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (_i + 1) / _questions.length,
                minHeight: 6,
                backgroundColor: kSoft,
                valueColor: const AlwaysStoppedAnimation(kTeal),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              children: [
                const Text('Quelle est la bonne réponse ?',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: kInk)),
                const SizedBox(height: 4),
                Text(q.text,
                    style: const TextStyle(fontSize: 16, color: kInk)),
                const SizedBox(height: 18),
                for (var k = 0; k < q.options.length; k++) ...[
                  _option(q, k),
                  const SizedBox(height: 10),
                ],
                if (_answered) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: (correct
                              ? const Color(0xFF2EB872)
                              : const Color(0xFFE05555))
                          .withAlpha(30),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(children: [
                      Icon(
                          correct
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          color: correct
                              ? const Color(0xFF2EB872)
                              : const Color(0xFFE05555),
                          size: 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  correct
                                      ? 'Bonne réponse ! 🎉'
                                      : 'Pas tout à fait...',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: kInk)),
                              Text(q.explanation,
                                  style: const TextStyle(color: kInk)),
                            ]),
                      ),
                    ]),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: GradientButton(
              label: _isLast ? 'Terminer' : 'Question suivante',
              onTap: _answered ? _next : null,
            ),
          ),
        ]),
      ),
    );
  }

  Widget _option(Question q, int k) {
    final isCorrect = k == q.correct;
    final isSelected = k == _selected;
    Color bg = Colors.white;
    Color fg = kInk;
    IconData? trailing;

    if (_answered && isCorrect) {
      bg = kPrimary;
      fg = Colors.white;
      trailing = Icons.check_rounded;
    } else if (_answered && isSelected) {
      bg = const Color(0xFFE05555);
      fg = Colors.white;
      trailing = Icons.close_rounded;
    }

    return SoftCard(
      color: bg,
      radius: 16,
      onTap: () => _choose(k),
      child: Row(children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: bg == Colors.white ? kSoft : Colors.white24,
          child: Text(String.fromCharCode(65 + k),
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w800, color: fg)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(q.options[k],
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600, color: fg)),
        ),
        if (trailing != null) Icon(trailing, color: Colors.white),
      ]),
    );
  }
}