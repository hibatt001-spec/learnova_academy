// Learnova Academy - Onboarding (Flutter, no external packages)
//
// 1) Mets ton logo dans: assets/images/logo.png
// 2) Dans pubspec.yaml:
//    flutter:
//      assets:
//        - assets/images/logo.png
import 'package:flutter/material.dart';

const kPrimary = Color(0xFF1B7A9E);
const kTeal = Color(0xFF33B5B5);
const kNavy = Color(0xFF123B5C);
const kBg = Color(0xFFF4FBFC);

class LearnovaOnboardingView extends StatefulWidget {
  const LearnovaOnboardingView({Key? key}) : super(key: key);

  @override
  State<LearnovaOnboardingView> createState() => _LearnovaOnboardingViewState();
}

class _LearnovaOnboardingViewState extends State<LearnovaOnboardingView> {
  final PageController _controller = PageController();
  int _page = 0;

  late final List<_PageData> _pages = [
    _PageData(
      title: 'Bienvenue chez\nLearnova Academy',
      subtitle: 'Apprendre, explorer, grandir : votre école de poche, '
          'où que vous soyez.',
      visual: const _WelcomeVisual(),
    ),
    _PageData(
      title: 'Apprenez à votre\npropre rythme',
      subtitle: 'Des modules interactifs courts, adaptés à votre emploi '
          'du temps. Seulement 15 minutes par jour.',
      visual: const _ModulesVisual(),
    ),
    _PageData(
      title: 'Liyo, votre\ncompagnon IA 24/7',
      subtitle: 'Réponses instantanées, résumés intelligents et aide '
          'aux exercices à tout moment.',
      visual: const _LiyoVisual(),
    ),
    _PageData(
      title: 'Pratiquez, testez,\nprogressez',
      subtitle: 'Quiz, badges et séries quotidiennes pour suivre votre '
          'progression sans effort.',
      visual: const _RewardsVisual(),
    ),
  ];

  bool get _isLast => _page == _pages.length - 1;

  void _next() {
    if (_isLast) {
      // TODO: Navigator.pushReplacement(... vers Login / Home)
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  void _skip() => _controller.animateToPage(
        _pages.length - 1,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: const [
                    Icon(Icons.school_rounded, color: kPrimary),
                    SizedBox(width: 8),
                    Text('Learnova',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: kNavy)),
                  ]),
                  AnimatedOpacity(
                    opacity: _isLast ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: TextButton(
                      onPressed: _isLast ? null : _skip,
                      child: const Text('Passer',
                          style: TextStyle(color: Colors.grey)),
                    ),
                  ),
                ],
              ),
            ),

            // Pages
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        Expanded(
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFDDF3F5), Color(0xFFEAF4FB)],
                              ),
                            ),
                            child: Center(child: p.visual),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          p.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 26,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              color: kNavy),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          p.subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: Colors.blueGrey.shade600),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pages.length, (i) {
                final active = i == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 8,
                  width: active ? 28 : 8,
                  decoration: BoxDecoration(
                    color: active ? kPrimary : kPrimary.withAlpha(60),
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),

            // Button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                ),
                onPressed: _next,
                child: Text(
                  _isLast ? 'Commencer' : 'Continuer',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageData {
  final String title;
  final String subtitle;
  final Widget visual;
  _PageData(
      {required this.title, required this.subtitle, required this.visual});
}

// ---------------------------------------------------------------------------
// Page 1 : Présentation de l'application
// ---------------------------------------------------------------------------
class _WelcomeVisual extends StatelessWidget {
  const _WelcomeVisual();

  @override
  Widget build(BuildContext context) {
    const words = [
      'Technologie',
      'Innovation',
      'Apprentissage',
      'Curiosité',
      'Confiance',
      'Avenir',
    ];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/logo.png',
            height: 170,
            errorBuilder: (_, __, ___) => const Icon(Icons.school_rounded,
                size: 120, color: kPrimary),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: words
                .map((w) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: kTeal.withAlpha(120)),
                      ),
                      child: Text(w,
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: kPrimary)),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Page 2 : Cours et modules
// ---------------------------------------------------------------------------
class _ModulesVisual extends StatelessWidget {
  const _ModulesVisual();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
                color: kNavy, borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: const [
              Icon(Icons.timer_rounded, color: Colors.white, size: 16),
              SizedBox(width: 6),
              Text('15 min / jour',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(height: 16),
          const _ModuleCard(Icons.calculate_rounded, 'Mathématiques', 0.8),
          const _ModuleCard(Icons.code_rounded, 'Programmation', 0.45),
          const _ModuleCard(Icons.translate_rounded, 'Langues', 0.2),
        ],
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  final IconData icon;
  final String name;
  final double progress;
  const _ModuleCard(this.icon, this.name, this.progress);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        CircleAvatar(
            backgroundColor: kTeal.withAlpha(50),
            child: Icon(icon, color: kPrimary)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: kNavy)),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: kTeal.withAlpha(40),
                  valueColor: const AlwaysStoppedAnimation(kTeal),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text('${(progress * 100).round()}%',
            style: const TextStyle(
                fontWeight: FontWeight.w700, color: kPrimary)),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Page 3 : Liyo, l'assistant IA
// ---------------------------------------------------------------------------
class _LiyoVisual extends StatelessWidget {
  const _LiyoVisual();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: const [
            CircleAvatar(
                radius: 22,
                backgroundColor: kPrimary,
                child: Icon(Icons.smart_toy_rounded, color: Colors.white)),
            SizedBox(width: 10),
            Text('Liyo',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: kNavy)),
            SizedBox(width: 8),
            Icon(Icons.circle, size: 10, color: Colors.green),
          ]),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerRight,
            child: _bubble('Peux-tu m\'expliquer les fractions ?', true),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: _bubble(
                'Bien sûr ! Imagine une pizza coupée en 4 parts : '
                'si tu en manges 1, tu as mangé 1/4. 🍕',
                false),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 8, children: const [
            Chip(label: Text('Résumé')),
            Chip(label: Text('Exercices')),
            Chip(label: Text('Exemples')),
          ]),
        ],
      ),
    );
  }

  Widget _bubble(String text, bool me) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 250),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: me ? kPrimary : Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(me ? 16 : 4),
          bottomRight: Radius.circular(me ? 4 : 16),
        ),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 13, color: me ? Colors.white : kNavy, height: 1.4)),
    );
  }
}

// ---------------------------------------------------------------------------
// Page 4 : Quiz, badges et streak
// ---------------------------------------------------------------------------
class _RewardsVisual extends StatelessWidget {
  const _RewardsVisual();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Streak
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Row(mainAxisSize: MainAxisSize.min, children: const [
              Icon(Icons.local_fire_department_rounded,
                  color: Colors.deepOrange),
              SizedBox(width: 8),
              Text('7 jours de suite !',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: kNavy)),
            ]),
          ),
          const SizedBox(height: 16),
          // Quiz
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Quiz : 3 × 4 = ?',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: kNavy)),
                const SizedBox(height: 10),
                Row(children: [
                  _option('10', false),
                  const SizedBox(width: 8),
                  _option('12', true),
                  const SizedBox(width: 8),
                  _option('14', false),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Badges
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: const [
              _Badge(Icons.star_rounded, Color(0xFFFFB703)),
              _Badge(Icons.emoji_events_rounded, kPrimary),
              _Badge(Icons.rocket_launch_rounded, kTeal),
            ],
          ),
        ],
      ),
    );
  }

  Widget _option(String t, bool correct) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: correct ? kTeal.withAlpha(60) : kBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: correct ? kTeal : Colors.transparent),
        ),
        child: Text(t,
            style: const TextStyle(
                fontWeight: FontWeight.w700, color: kNavy)),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _Badge(this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        color: color.withAlpha(40),
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: Icon(icon, color: color, size: 30),
    );
  }
}