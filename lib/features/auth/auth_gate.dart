import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../home/home_view.dart';
import '../../models/verify_email_view.dart';
import '../../models/welcome_view.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    // userChanges() (et pas authStateChanges()) : l'écran se met à jour aussi
    // quand l'e-mail est vérifié ou que le profil change.
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Une erreur est survenue.')),
          );
        }

        // initialData = utilisateur déjà connu : pas d'écran de chargement
        // inutile au démarrage (affichage immédiat).
        final user = snapshot.data;

        if (user == null) return const WelcomeView();

        if (!user.emailVerified) {
          return const VerifyEmailView(onVerified: _refreshUser);
        }

        return const HomeView();
      },
    );
  }

  static Future<void> _refreshUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await user.reload();
    // Force un nouvel événement userChanges() pour que AuthGate se reconstruise.
    await FirebaseAuth.instance.currentUser?.getIdToken(true);
  }
}
