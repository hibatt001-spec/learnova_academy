import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/theme/colors.dart';

class VerifyEmailView extends StatefulWidget {
  final Future<void> Function() onVerified;
  const VerifyEmailView({super.key, required this.onVerified});

  @override
  State<VerifyEmailView> createState() => _VerifyEmailViewState();
}

class _VerifyEmailViewState extends State<VerifyEmailView> {
  Timer? _poll;
  Timer? _cooldownTimer;
  int _cooldown = 0;
  bool _checking = false;
  String? _info;

  @override
  void initState() {
    super.initState();
    // Vérifie toutes les 3 secondes si l'utilisateur a cliqué sur le lien.
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _check());
  }

  @override
  void dispose() {
    _poll?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    if (_checking) return; // évite d'empiler des requêtes réseau
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    _checking = true;
    try {
      await user.reload();
      if (FirebaseAuth.instance.currentUser?.emailVerified ?? false) {
        _poll?.cancel();
        await widget.onVerified();
      }
    } catch (_) {
      // Réseau coupé: on réessaiera au prochain tour.
    } finally {
      _checking = false;
    }
  }

  Future<void> _resend() async {
    try {
      await FirebaseAuth.instance.currentUser?.sendEmailVerification();
      if (!mounted) return;
      setState(() {
        _info = 'E-mail envoyé. Vérifiez aussi vos spams.';
        _cooldown = 60;
      });
      _cooldownTimer?.cancel();
      _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted || _cooldown <= 1) {
          t.cancel();
        }
        if (mounted) setState(() => _cooldown = _cooldown > 0 ? _cooldown - 1 : 0);
      });
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _info = e.code == 'too-many-requests'
          ? 'Trop de demandes. Réessayez plus tard.'
          : 'Erreur : ${e.code}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    return Scaffold(
      backgroundColor: kCream,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                    color: kInk.withAlpha(20), shape: BoxShape.circle),
                child: const Icon(Icons.mark_email_read_rounded,
                    size: 64, color: kInk),
              ),
              const SizedBox(height: 28),
              const Text('Vérifiez votre e-mail',
                  style: TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w800, color: kInk)),
              const SizedBox(height: 12),
              Text(
                  'Nous avons envoyé un lien de vérification à\n$email\n'
                  'Cliquez dessus pour activer votre compte.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(height: 1.5, color: kInk)),
              const SizedBox(height: 24),
              const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5)),
              const SizedBox(height: 8),
              const Text('En attente de vérification...',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
              if (_info != null) ...[
                const SizedBox(height: 12),
                Text(_info!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: kInk)),
              ],
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kInk,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  onPressed: _cooldown > 0 ? null : _resend,
                  child: Text(_cooldown > 0
                      ? 'Renvoyer ($_cooldown s)'
                      : "Renvoyer l'e-mail"),
                ),
              ),
              TextButton(
                onPressed: () => FirebaseAuth.instance.signOut(),
                child: const Text('Utiliser un autre compte',
                    style: TextStyle(color: kInk)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
