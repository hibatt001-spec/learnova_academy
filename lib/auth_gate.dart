import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'home_view.dart';
import 'verify_email_view.dart';
import 'welcome_view.dart';

/// Decide quelle page afficher:
///  - pas connecte        -> WelcomeView (puis Sign in / Sign up)
///  - connecte, non verifie -> VerifyEmailView
///  - connecte et verifie  -> HomeView
/// Firebase garde la session: l'utilisateur reste connecte
/// jusqu'a ce qu'il fasse Logout.
class AuthGate extends StatefulWidget {
  const AuthGate({Key? key}) : super(key: key);

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final user = FirebaseAuth.instance.currentUser;
        if (user == null) return const WelcomeView();
        if (!user.emailVerified) {
          return VerifyEmailView(onVerified: () => setState(() {}));
        }
        return const HomeView();
      },
    );
  }
}