import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/decor.dart';
import '../../models/ui.dart';

/// Écran "Mes informations": modifier le nom, voir l'e-mail,
/// changer le mot de passe.
class EditProfileView extends StatefulWidget {
  const EditProfileView({super.key});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: _user?.displayName ?? '');
  // Créé une seule fois (avant: recréé à chaque build => fuite mémoire).
  late final TextEditingController _email =
      TextEditingController(text: _user?.email ?? '');
  bool _saving = false;
  String? _error;

  User? get _user => FirebaseAuth.instance.currentUser;

  /// true si le compte a été créé avec e-mail + mot de passe
  bool get _hasPassword =>
      _user?.providerData.any((p) => p.providerId == 'password') ?? false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  String? _validateName(String? v) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'Veuillez saisir votre nom complet.';
    if (value.length < 2) return 'Le nom est trop court.';
    return null;
  }

  Future<void> _save() async {
    if (_saving) return; // pas de double envoi
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final newName = _name.text.trim();
      // Évite un appel réseau inutile si rien n'a changé.
      if (newName != (_user?.displayName ?? '')) {
        await _user?.updateDisplayName(newName);
        await _user?.reload();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Informations mises à jour.')));
      Navigator.of(context).pop();
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _error = e.code == 'network-request-failed'
            ? 'Pas de connexion internet.'
            : 'Mise à jour impossible (${e.code}).');
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Une erreur est survenue.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changePassword() async {
    final email = _user?.email;
    if (email == null) return;
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Un e-mail pour changer votre mot de passe a été '
              'envoyé à $email.')));
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = 'Envoi impossible (${e.code}).');
    }
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    bool enabled = true,
  }) {
    const none = InputBorder.none;
    return SoftCard(
      padding: EdgeInsets.zero,
      radius: 24,
      child: TextFormField(
        controller: controller,
        enabled: enabled && !_saving,
        validator: validator,
        textCapitalization: TextCapitalization.words,
        style: TextStyle(color: enabled ? kInk : kInk.withAlpha(150)),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: kPrimary.withAlpha(190)),
          prefixIcon: Icon(icon, color: kInk),
          border: none,
          enabledBorder: none,
          focusedBorder: none,
          errorBorder: none,
          focusedErrorBorder: none,
          disabledBorder: none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
          errorStyle: const TextStyle(color: Color(0xFFC62828)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayName = (_user?.displayName ?? '').trim();
    final initial = displayName.isEmpty ? '?' : displayName[0].toUpperCase();

    return Scaffold(
      backgroundColor: kCream,
      body: SafeArea(
        child: Column(children: [
          const SubHeader(title: 'Mes informations'),
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
                const SizedBox(height: 24),
                Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(children: [
                    _field(
                      controller: _name,
                      label: 'Nom complet',
                      icon: Icons.person_outline,
                      validator: _validateName,
                    ),
                    const SizedBox(height: 14),
                    _field(
                      controller: _email,
                      label: 'Adresse e-mail',
                      icon: Icons.mail_outline_rounded,
                      enabled: false,
                    ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: Text("L'adresse e-mail ne peut pas être modifiée ici.",
                      style:
                          TextStyle(fontSize: 12, color: kInk.withAlpha(150))),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withAlpha(25),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(_error!,
                        style: const TextStyle(color: Color(0xFFC62828))),
                  ),
                ],
                const SizedBox(height: 22),
                GradientButton(
                  label: 'Enregistrer',
                  loading: _saving,
                  onTap: _saving ? null : _save,
                ),
                const SizedBox(height: 28),
                const Text('Sécurité',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: kInk)),
                const SizedBox(height: 10),
                if (_hasPassword)
                  SoftCard(
                    onTap: _changePassword,
                    child: Row(children: [
                      const Icon(Icons.lock_reset_rounded, color: kPrimary),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text('Changer le mot de passe',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, color: kInk)),
                      ),
                      Icon(Icons.chevron_right_rounded,
                          color: kInk.withAlpha(150)),
                    ]),
                  )
                else
                  SoftCard(
                    child: Row(children: [
                      const Icon(Icons.info_outline_rounded, color: kPrimary),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                            'Vous êtes connecté avec Google : le mot de passe '
                            'est géré par votre compte Google.',
                            style: TextStyle(
                                fontSize: 13, color: kInk.withAlpha(190))),
                      ),
                    ]),
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
