import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../core/data/data.dart';

/// Clé de jour "2026-11-28" (heure locale de l'appareil).
String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// "25min", "3h", "3h05"
String formatStudyTime(int seconds) {
  final m = seconds ~/ 60;
  if (m < 60) return '${m}min';
  final h = m ~/ 60;
  final r = m % 60;
  return r == 0 ? '${h}h' : '${h}h${r.toString().padLeft(2, '0')}';
}

/// Progression d'un utilisateur = document Firestore `users/{uid}`.
@immutable
class UserProgress {
  /// matière -> nombre de séances terminées (0 à kTotalSeances)
  final Map<String, int> seancesDone;
  final int lessons;
  final int quizzes;
  final int studySeconds;
  final int streak;
  final String? lastStudyDay;
  final String? todayDay;
  final int todayLessons;

  const UserProgress({
    this.seancesDone = const {},
    this.lessons = 0,
    this.quizzes = 0,
    this.studySeconds = 0,
    this.streak = 0,
    this.lastStudyDay,
    this.todayDay,
    this.todayLessons = 0,
  });

  static const empty = UserProgress();

  static int _int(Object? v) => v is num ? v.toInt() : 0;
  static String? _str(Object? v) => v is String ? v : null;
  static int _limit(int v, int max) => v < 0 ? 0 : (v > max ? max : v);

  factory UserProgress.fromMap(Map<String, dynamic>? m) {
    if (m == null) return empty;
    final raw = m['seancesDone'];
    final seances = <String, int>{};
    if (raw is Map) {
      for (final e in raw.entries) {
        seances[e.key.toString()] = _limit(_int(e.value), kTotalSeances);
      }
    }
    return UserProgress(
      seancesDone: seances,
      lessons: _int(m['lessons']),
      quizzes: _int(m['quizzes']),
      studySeconds: _int(m['studySeconds']),
      streak: _int(m['streak']),
      lastStudyDay: _str(m['lastStudyDay']),
      todayDay: _str(m['todayDay']),
      todayLessons: _int(m['todayLessons']),
    );
  }

  /// Séances terminées (0..50)
  int seancesFor(String subjectId) => seancesDone[subjectId] ?? 0;

  /// Chapitres terminés (0..5)
  int chaptersFor(String subjectId) {
    var left = seancesFor(subjectId);
    var chapters = 0;
    for (final size in chapterSizesFor(subjectId)) {
      if (left < size) break;
      left -= size;
      chapters++;
    }
    return chapters;
  }

  int percentFor(String subjectId) =>
      (seancesFor(subjectId) * 100 / totalSeancesFor(subjectId)).round();

  /// Progression globale 0.0 -> 1.0
  double get overall {
    if (subjects.isEmpty) return 0;
    var sum = 0.0;
    for (final s in subjects) {
      sum += seancesFor(s.id) / totalSeancesFor(s.id);
    }
    return sum / subjects.length;
  }

  int get completedSubjects =>
      subjects.where((s) => seancesFor(s.id) >= totalSeancesFor(s.id)).length;

  /// Série en cours : retombe à 0 si on n'a pas étudié hier ni aujourd'hui.
  int get currentStreak {
    final last = lastStudyDay;
    if (last == null) return 0;
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    return (last == dayKey(now) || last == dayKey(yesterday)) ? streak : 0;
  }

  /// Leçons terminées aujourd'hui.
  int get todayDone => todayDay == dayKey(DateTime.now()) ? todayLessons : 0;

  /// Matière à proposer pour "Continuer": la plus avancée non terminée.
  Subject get nextSubject {
    Subject? best;
    for (final s in subjects) {
      final n = seancesFor(s.id);
      if (n >= totalSeancesFor(s.id)) continue;
      if (best == null || n > seancesFor(best.id)) best = s;
    }
    return best ?? subjects.first;
  }
}

/// Une seule écoute Firestore pour toute l'application (au lieu d'une par
/// écran) : moins de lectures, moins de batterie, écrans toujours cohérents.
class ProgressService extends ChangeNotifier {
  ProgressService._();
  static final ProgressService instance = ProgressService._();

  /// Plafond de temps d'étude compté par étape (évite 8h si l'écran reste
  /// ouvert toute la nuit).
  static const int _maxSecondsPerStep = 30 * 60;

  UserProgress _progress = UserProgress.empty;
  UserProgress get progress => _progress;

  bool _loaded = false;
  bool get loaded => _loaded;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;
  String? _uid;

  DocumentReference<Map<String, dynamic>>? get _doc {
    final uid = _uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid);
  }

  /// À appeler quand l'utilisateur est connecté (HomeView.initState).
  void start() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid == _uid) return;
    stop();
    _uid = uid;
    _sub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen(
      (snap) {
        _progress = UserProgress.fromMap(snap.data());
        _loaded = true;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('Progress stream error: $e');
        _loaded = true;
        notifyListeners();
      },
    );
  }

  /// À appeler à la déconnexion (HomeView.dispose).
  void stop() {
    unawaited(_sub?.cancel());
    _sub = null;
    _uid = null;
    _progress = UserProgress.empty;
    _loaded = false;
  }

  /// Marque une séance comme terminée ([stepIndex] = index global 0..49).
  ///
  /// - On ne peut valider que la séance en cours (ou rejouer une séance déjà
  ///   terminée, ce qui ne compte que le temps et la série).
  /// - Ne PAS attendre (await) : sans internet la requête reste en attente,
  ///   mais l'écran est mis à jour tout de suite grâce au cache local.
  void completeStep({
    required String subjectId,
    required int stepIndex,
    required bool isQuiz,
    int studySeconds = 0,
  }) {
    final doc = _doc;
    if (doc == null) return;

    final p = _progress;
    final current = p.seancesFor(subjectId);
    if (stepIndex > current) return; // séance encore verrouillée

    final firstTime =
        stepIndex == current && current < totalSeancesFor(subjectId);
    final newSeances = firstTime ? current + 1 : current;

    final now = DateTime.now();
    final today = dayKey(now);
    final yesterday = dayKey(DateTime(now.year, now.month, now.day - 1));

    var streak = p.streak;
    if (p.lastStudyDay != today) {
      streak = p.lastStudyDay == yesterday ? p.streak + 1 : 1;
    }

    final newLesson = firstTime && !isQuiz;
    final todayLessons =
        (p.todayDay == today ? p.todayLessons : 0) + (newLesson ? 1 : 0);
    final secs = studySeconds < 0
        ? 0
        : (studySeconds > _maxSecondsPerStep ? _maxSecondsPerStep : studySeconds);

    final data = <String, Object>{
      'seancesDone': {subjectId: newSeances},
      'streak': streak,
      'lastStudyDay': today,
      'todayDay': today,
      'todayLessons': todayLessons,
      if (secs > 0) 'studySeconds': FieldValue.increment(secs),
      if (newLesson) 'lessons': FieldValue.increment(1),
      if (firstTime && isQuiz) 'quizzes': FieldValue.increment(1),
    };

    unawaited(
      doc.set(data, SetOptions(merge: true)).catchError((Object e) {
        debugPrint('completeStep error: $e');
      }),
    );
  }
}