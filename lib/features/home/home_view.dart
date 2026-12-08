import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import 'home_tab.dart';
import '../liyo/liyo_view.dart';
import '../profile/profile_view.dart';
import '../progress/progress_service.dart';
import '../progress/progress_view.dart';
import '../../models/subjects_view.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  int _index = 0;

  /// Onglets déjà ouverts. Les autres ne sont pas construits au démarrage
  /// (démarrage plus rapide, moins de mémoire), puis gardent leur état.
  final Set<int> _visited = {0};

  @override
  void initState() {
    super.initState();
    // Une seule écoute Firestore pour toute la progression.
    ProgressService.instance.start();
  }

  @override
  void dispose() {
    ProgressService.instance.stop();
    super.dispose();
  }

  void _select(int i) {
    if (i == _index) return;
    setState(() {
      _index = i;
      _visited.add(i);
    });
  }

  Widget _tab(int i) {
    if (!_visited.contains(i)) return const SizedBox.shrink();
    switch (i) {
      case 0:
        return HomeTab(onSeeAll: () => _select(1));
      case 1:
        return const SubjectsView();
      case 2:
        return const LiyoView();
      case 3:
        return const ProgressView();
      default:
        return const ProfileView();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kCream,
      body: IndexedStack(
        index: _index,
        children: List.generate(5, _tab),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        backgroundColor: Colors.white,
        indicatorColor: kSoft,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded, color: kPrimary),
              label: 'Accueil'),
          NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded, color: kPrimary),
              label: 'Cours'),
          NavigationDestination(
              icon: Icon(Icons.smart_toy_outlined),
              selectedIcon: Icon(Icons.smart_toy_rounded, color: kPrimary),
              label: 'Liyo AI'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded, color: kPrimary),
              label: 'Progrès'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person_rounded, color: kPrimary),
              label: 'Profil'),
        ],
      ),
    );
  }
}
