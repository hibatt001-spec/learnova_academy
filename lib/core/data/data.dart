// Contenu pédagogique (matières + leçons + questions).
//
// Le CONTENU reste ici (rapide et disponible hors-ligne).
// La PROGRESSION de chaque utilisateur est dans Firestore
// (voir progress_service.dart).
//
// Pour ajouter une matière : crée un SubjectContent et ajoute-le dans
// kContent avec l'id de la matière (ex: 'physique').
import 'package:flutter/material.dart';

/// Structure du parcours : 5 chapitres x 10 séances = 50 séances par matière.
const int kChapters = 5;
const int kSeancesPerChapter = 10;
const int kTotalSeances = kChapters * kSeancesPerChapter; // 50

/// La dernière séance (la 10ème) de chaque chapitre est un quiz.
bool isQuizSeance(int s) => s % kSeancesPerChapter == kSeancesPerChapter - 1;

/// Part de bonnes réponses nécessaire pour valider un quiz.
const double kQuizPassRatio = 0.6;

/// Objectif quotidien : nombre de leçons à terminer par jour.
const int kDailyGoal = 1;

class Subject {
  /// Identifiant stable utilisé comme clé dans Firestore (ne pas changer).
  final String id;
  final String name;
  final String short;
  final IconData icon;
  final Color color;
  final int lessons;
  final String category; // Sciences / Langues / Tech
  const Subject(this.id, this.name, this.short, this.icon, this.color,
      this.lessons, this.category);
}

const subjects = <Subject>[
  Subject('maths', 'Mathématiques', 'Maths', Icons.functions_rounded,
      Color(0xFF3F7CDB), 12, 'Sciences'),
  Subject('physique', 'Physique', 'Physique', Icons.bubble_chart_rounded,
      Color(0xFF6C5CE7), 8, 'Sciences'),
  Subject('chimie', 'Chimie', 'Chimie', Icons.science_rounded,
      Color(0xFFF2A93B), 6, 'Sciences'),
  Subject('info', 'Informatique', 'Informatique', Icons.computer_rounded,
      Color(0xFF8E5CE0), 10, 'Tech'),
  Subject('langues', 'Langues', 'Langues', Icons.translate_rounded,
      Color(0xFF2BA3A8), 8, 'Langues'),
  Subject('sciences', 'Sciences', 'Sciences', Icons.biotech_rounded,
      Color(0xFF7B61D9), 7, 'Sciences'),
];

class Question {
  final String text;
  final List<String> options;
  final int correct; // index de la bonne réponse
  final String explanation;
  const Question(this.text, this.options, this.correct, this.explanation);
}

/// Une leçon : titre, texte du tableau noir et 3 onglets
/// (Explication, Exemples, Résumé).
class Lesson {
  final String title;
  final String board;
  final List<String> contents;
  const Lesson(this.title, this.board, this.contents);
}

/// Tout le contenu d'une matière.
class SubjectContent {
  final Lesson discovery; // étape 0
  final Lesson lesson; // étape 1
  final List<Question> exercises; // étape 2
  final List<Question> evaluation; // étape 3
  final List<Question> challenge; // étape 4
  const SubjectContent({
    required this.discovery,
    required this.lesson,
    required this.exercises,
    required this.evaluation,
    required this.challenge,
  });

  /// [seance] = index global de la séance (0..49).
  /// La 1ère séance de chaque chapitre = découverte, les autres = leçon.
  Lesson lessonFor(int seance) =>
      seance % kSeancesPerChapter == 0 ? discovery : lesson;

  /// Questions du quiz selon le chapitre (on alterne en attendant le vrai
  /// contenu de chaque chapitre).
  List<Question> questionsFor(int seance) {
    switch ((seance ~/ kSeancesPerChapter) % 3) {
      case 1:
        return evaluation;
      case 2:
        return challenge;
      default:
        return exercises;
    }
  }
}

// ------------------------------------------------------------ Contenu

const _mathsContent = SubjectContent(
  discovery: Lesson(
    'Découverte : les nombres',
    'N ⊂ Z ⊂ Q ⊂ R',
    [
      'Les nombres se rangent en ensembles : les entiers naturels (N), '
          'les entiers relatifs (Z), les rationnels (Q) et les réels (R). '
          'Chaque ensemble contient le précédent.',
      'Exemples : 5 ∈ N, −3 ∈ Z, 1/2 ∈ Q, √2 ∈ R.',
      'Retiens : N ⊂ Z ⊂ Q ⊂ R.',
    ],
  ),
  lesson: Lesson(
    'Leçon : Les nombres réels',
    'R = Q ∪ I\nI = irrationnels',
    [
      'Les nombres réels comprennent les nombres rationnels et irrationnels. '
          'Chaque point de la droite numérique correspond à un nombre réel.',
      'Exemples : 3 et −2 sont des entiers, 1/2 est un rationnel, '
          '√2 et π sont des irrationnels.',
      'R = Q ∪ I : un nombre réel est soit rationnel, soit irrationnel.',
    ],
  ),
  exercises: [
    Question('La valeur de √16 est :', ['2', '4', '8', '16'], 1, '√16 = 4'),
    Question('Quel nombre est irrationnel ?', ['1/2', '0,25', '√2', '3'], 2,
        "√2 ne peut pas s'écrire sous forme de fraction."),
    Question('π est un nombre :',
        ['Entier', 'Rationnel', 'Irrationnel', 'Négatif'], 2,
        'π a une infinité de décimales sans motif répété.'),
    Question('Combien font 3² + 4² ?', ['7', '12', '25', '49'], 2, '9 + 16 = 25'),
    Question('Quelle est la valeur de 2³ ?', ['6', '8', '9', '5'], 1,
        '2 × 2 × 2 = 8'),
  ],
  evaluation: [
    Question('Quel nombre est un entier naturel ?',
        ['−3', '0', '1/2', '√2'], 1, '0 est un entier naturel.'),
    Question('Simplifier 6/8 :', ['2/3', '3/4', '4/3', '1/2'], 1,
        'On divise par 2 : 6/8 = 3/4.'),
    Question('Combien font (−2) × (−5) ?', ['−10', '10', '−7', '7'], 1,
        'Moins par moins donne plus : 10.'),
    Question('La valeur de √9 est :', ['3', '9', '4,5', '81'], 0, '3 × 3 = 9'),
    Question('Un nombre décimal périodique est :',
        ['Irrationnel', 'Rationnel', 'Imaginaire', 'Négatif'], 1,
        '1/3 = 0,333… est rationnel.'),
  ],
  challenge: [
    Question('Combien font 5² − 3² ?', ['4', '16', '34', '8'], 1,
        '25 − 9 = 16'),
    Question('Quel est le plus grand nombre ?',
        ['√10', '3', 'π', '3,2'], 3, '√10 ≈ 3,16 ; π ≈ 3,14 ; 3,2 est le plus grand.'),
    Question('Quel nombre est irrationnel ?',
        ['√49', '√50', '√64', '√81'], 1,
        '50 n\'est pas un carré parfait, donc √50 est irrationnel.'),
    Question('Combien font 2⁴ ÷ 2² ?', ['2', '4', '8', '16'], 1,
        '16 ÷ 4 = 4'),
    Question('R est égal à :', ['Q ∩ I', 'Q ∪ I', 'Q − I', 'N ∪ Z'], 1,
        'R = Q ∪ I'),
  ],
);

/// Contenu par défaut tant qu'une matière n'est pas remplie.
const _comingSoon = SubjectContent(
  discovery: Lesson('Bientôt disponible', 'Bientôt...', [
    'Le contenu de cette matière arrive bientôt.',
    'Reviens très vite !',
    'À suivre.',
  ]),
  lesson: Lesson('Bientôt disponible', 'Bientôt...', [
    'Le contenu de cette matière arrive bientôt.',
    'Reviens très vite !',
    'À suivre.',
  ]),
  exercises: [],
  evaluation: [],
  challenge: [],
);

/// id de la matière -> contenu. Ajoute ici les autres matières.
const kContent = <String, SubjectContent>{
  'maths': _mathsContent,
};

SubjectContent contentFor(String? subjectId) =>
    kContent[subjectId] ?? _comingSoon;

/// Vrai si la matière a du vrai contenu.
bool hasContent(String? subjectId) => kContent.containsKey(subjectId);