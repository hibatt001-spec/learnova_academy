import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/data/data.dart';
import 'progress_service.dart';
import '../../models/ui.dart';

class ProgressView extends StatefulWidget {
  const ProgressView({super.key});

  @override
  State<ProgressView> createState() => _ProgressViewState();
}

class _ProgressViewState extends State<ProgressView> {
  bool _detail = false;

  Widget _seg(String label, bool active, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: active ? kPrimary : Colors.transparent,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : kInk)),
          ),
        ),
      );

  Widget _stat(String value, String label) => Expanded(
        child: SoftCard(
          child: Column(children: [
            Text(value,
                style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w800, color: kPrimary)),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(color: kInk.withAlpha(170), fontSize: 13)),
          ]),
        ),
      );

  Widget _badge(_BadgeInfo b) {
    final color = b.unlocked ? b.color : const Color(0xFFB5C0CA);
    return SizedBox(
      width: 74,
      child: Column(children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: color.withAlpha(b.unlocked ? 40 : 25),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
          ),
          child: Icon(b.unlocked ? b.icon : Icons.lock_outline_rounded,
              color: color, size: b.unlocked ? 30 : 24),
        ),
        const SizedBox(height: 6),
        Text(b.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: b.unlocked ? kInk : kInk.withAlpha(120))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: kCream,
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: ProgressService.instance,
          builder: (context, _) {
            final p = ProgressService.instance.progress;
            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                const ScreenHeader(title: 'Mon progrès', bell: false),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    decoration: BoxDecoration(
                        color: kSoft, borderRadius: BorderRadius.circular(26)),
                    child: Row(children: [
                      _seg("Vue d'ensemble", !_detail,
                          () => setState(() => _detail = false)),
                      _seg('Détail', _detail,
                          () => setState(() => _detail = true)),
                    ]),
                  ),
                ),
                const SizedBox(height: 18),
                if (!_detail) ..._overview(p) else ..._details(p),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _overview(UserProgress p) {
    final percent = (p.overall * 100).round();
    final badges = <_BadgeInfo>[
      _BadgeInfo(Icons.star_rounded, const Color(0xFF8A96A3), 'Premier pas',
          p.lessons >= 1),
      _BadgeInfo(Icons.local_fire_department_rounded, const Color(0xFFF2A93B),
          'Série de 3j', p.currentStreak >= 3),
      _BadgeInfo(Icons.emoji_events_rounded, const Color(0xFF8E5CE0),
          '3 quiz', p.quizzes >= 3),
      _BadgeInfo(Icons.workspace_premium_rounded, const Color(0xFF1B7A9E),
          'Matière finie', p.completedSubjects >= 1),
    ];

    return [
      Center(
        child: Ring(
          value: p.overall,
          size: 190,
          stroke: 16,
          center: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('$percent%',
                style: const TextStyle(
                    fontSize: 38, fontWeight: FontWeight.w800, color: kInk)),
            const Text('Progression globale',
                style: TextStyle(fontSize: 12, color: kInk)),
          ]),
        ),
      ),
      const SizedBox(height: 20),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          Row(children: [
            _stat('${p.lessons}', 'Leçons'),
            const SizedBox(width: 12),
            _stat('${p.quizzes}', 'Quiz'),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            _stat(formatStudyTime(p.studySeconds), "Temps d'étude"),
            const SizedBox(width: 12),
            _stat('${p.currentStreak}j', 'Série'),
          ]),
          const SizedBox(height: 22),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('Mes réussites',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (final b in badges) _badge(b)],
          ),
        ]),
      ),
    ];
  }

  List<Widget> _details(UserProgress p) => [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [
            for (final s in subjects) ...[
              SoftCard(
                child: Row(children: [
                  Icon(s.icon, color: s.color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, color: kInk)),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: p.percentFor(s.id) / 100,
                              minHeight: 7,
                              backgroundColor: kSoft,
                              valueColor: AlwaysStoppedAnimation(s.color),
                            ),
                          ),
                        ]),
                  ),
                  const SizedBox(width: 12),
                  Text('${p.percentFor(s.id)}%',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, color: kPrimary)),
                ]),
              ),
              const SizedBox(height: 12),
            ],
          ]),
        ),
      ];
}

class _BadgeInfo {
  final IconData icon;
  final Color color;
  final String label;
  final bool unlocked;
  const _BadgeInfo(this.icon, this.color, this.label, this.unlocked);
}