import 'package:flutter/material.dart';

import '../core/theme/colors.dart';
import '../core/data/data.dart';
import '../features/learning/path_view.dart';
import '../features/progress/progress_service.dart';
import 'ui.dart';

class SubjectsView extends StatefulWidget {
  const SubjectsView({super.key});

  @override
  State<SubjectsView> createState() => _SubjectsViewState();
}

class _SubjectsViewState extends State<SubjectsView> {
  String _query = '';
  String _cat = 'Tout';
  static const _cats = ['Tout', 'Sciences', 'Langues', 'Tech'];

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final list = subjects
        .where((s) =>
            (_cat == 'Tout' || s.category == _cat) &&
            s.name.toLowerCase().contains(q))
        .toList();

    return ColoredBox(
      color: kCream,
      child: SafeArea(
        bottom: false,
        child: Column(children: [
          const ScreenHeader(title: 'Mes matières'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              radius: 16,
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  icon: Icon(Icons.search_rounded, color: kPrimary),
                  hintText: 'Rechercher une matière...',
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: _cats.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final selected = _cats[i] == _cat;
                return ChoiceChip(
                  label: Text(_cats[i]),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: kPrimary,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                      color: selected ? Colors.white : kInk,
                      fontWeight: FontWeight.w600),
                  onSelected: (_) => setState(() => _cat = _cats[i]),
                );
              },
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('Aucune matière trouvée.'))
                : ListenableBuilder(
                    listenable: ProgressService.instance,
                    builder: (context, _) {
                      final p = ProgressService.instance.progress;
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => _item(context, list[i], p),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _item(BuildContext context, Subject s, UserProgress p) {
    return SoftCard(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => PathView(subject: s))),
      child: Row(children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
              color: s.color.withAlpha(35),
              borderRadius: BorderRadius.circular(14)),
          child: Icon(s.icon, color: s.color, size: 28),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.name,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 16, color: kInk)),
            const SizedBox(height: 2),
            Text('${s.lessons} leçons • ${p.percentFor(s.id)}%',
                style: TextStyle(color: kInk.withAlpha(150), fontSize: 13)),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: kPrimary),
      ]),
    );
  }
}
