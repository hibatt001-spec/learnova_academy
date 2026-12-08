import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'about_view.dart';
import '../../core/theme/colors.dart';
import 'edit_profile_view.dart';
import '../../models/ui.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  void _soon(BuildContext context) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Bientôt disponible.')));
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text('Vous devrez vous reconnecter la prochaine fois.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Déconnexion')),
        ],
      ),
    );
    if (ok == true) await FirebaseAuth.instance.signOut();
  }

  // ------------------------------------------------------------ Langue
  void _showLanguages(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Langue',
                  style: TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800, color: kInk)),
            ),
            const SizedBox(height: 8),
            _langTile('FR', 'Français', selected: true),
            _langTile('ع', 'العربية',
                subtitle: 'Arabe • Bientôt disponible', locked: true),
            _langTile('EN', 'English',
                subtitle: 'Anglais • Bientôt disponible', locked: true),
          ]),
        ),
      ),
    );
  }

  Widget _langTile(String code, String label,
      {String? subtitle, bool selected = false, bool locked = false}) {
    final dim = kInk.withAlpha(120);
    return ListTile(
      enabled: !locked,
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: locked ? kSoft : kPrimary,
        child: Text(code,
            style: TextStyle(
                color: locked ? dim : Colors.white,
                fontWeight: FontWeight.w800)),
      ),
      title: Text(label,
          style: TextStyle(
              fontWeight: FontWeight.w700, color: locked ? dim : kInk)),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: selected
          ? const Icon(Icons.check_circle_rounded, color: kPrimary)
          : const Icon(Icons.lock_outline_rounded),
    );
  }

  Widget _tile(IconData icon, String label,
      {String? value, Color? color, required VoidCallback onTap}) {
    final c = color ?? kInk;
    return ListTile(
      leading: Icon(icon, color: color ?? kPrimary),
      title:
          Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: c)),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (value != null)
          Text(value, style: TextStyle(color: kInk.withAlpha(150))),
        Icon(Icons.chevron_right_rounded, color: c.withAlpha(150)),
      ]),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    // userChanges(): l'écran se met à jour dès que le nom est modifié
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, snap) {
        final user = snap.data;
        final name = (user?.displayName ?? '').trim();
        final initial = name.isEmpty ? '?' : name[0].toUpperCase();

        return ColoredBox(
          color: kCream,
          child: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 46,
                    backgroundColor: kPrimary,
                    child: Text(initial,
                        style: const TextStyle(
                            fontSize: 38,
                            color: Colors.white,
                            fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(name.isEmpty ? 'Étudiant' : name,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: kInk)),
                ),
                Center(
                  child: Text(user?.email ?? 'Étudiant(e)',
                      style: TextStyle(color: kInk.withAlpha(150))),
                ),
                const SizedBox(height: 20),
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(children: [
                    _tile(Icons.person_outline, 'Mes informations',
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const EditProfileView()))),
                    _tile(Icons.language_rounded, 'Langue',
                        value: 'Français',
                        onTap: () => _showLanguages(context)),
                    _tile(Icons.notifications_none_rounded, 'Notifications',
                        onTap: () => _soon(context)),
                    _tile(Icons.wb_sunny_outlined, 'Thème',
                        value: 'Clair', onTap: () => _soon(context)),
                    _tile(Icons.volume_up_outlined, 'Son & Voix',
                        onTap: () => _soon(context)),
                    
                    _tile(
                        Icons.info_outline_rounded,
                        'À propos',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AboutView(),
                            ),
                          );
                        },
                      ),
                    _tile(Icons.logout_rounded, 'Déconnexion',
                        color: const Color(0xFFD64545),
                        onTap: () => _logout(context)),
                  ]),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}