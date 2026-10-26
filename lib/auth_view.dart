import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'colors.dart';

/// Page "Se connecter" / "Créer mon compte".
/// [isLogin] = true  -> formulaire de connexion
/// [isLogin] = false -> formulaire d'inscription
class AuthView extends StatefulWidget {
  final bool isLogin;
  const AuthView({Key? key, this.isLogin = true}) : super(key: key);

  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  late bool _isLogin = widget.isLogin;
  bool _loading = false;
  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _acceptedTerms = false;
  String? _termsError;
  String? _error;

  static final _emailRegex = RegExp(r'^[\w\-.+]+@([\w\-]+\.)+[\w\-]{2,}$');

  late final TapGestureRecognizer _termsTap = TapGestureRecognizer()
    ..onTap = () => _showLegal("Conditions d'utilisation", _termsText);
  late final TapGestureRecognizer _privacyTap = TapGestureRecognizer()
    ..onTap = () => _showLegal('Politique de confidentialité', _privacyText);

  // TODO: remplacez ces textes par vos vrais documents juridiques.
  static const _termsText =
      "Ici, placez le texte de vos Conditions d'utilisation.\n\n"
      "En créant un compte, vous acceptez d'utiliser Learnova Academy "
      "de manière responsable et conformément à la loi.";
  static const _privacyText =
      'Ici, placez le texte de votre Politique de confidentialité.\n\n'
      'Nous collectons uniquement les données nécessaires au '
      'fonctionnement de votre compte (nom, adresse e-mail).';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // Validation
  // ---------------------------------------------------------------------
  String? _validateName(String? v) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'Veuillez saisir votre nom complet.';
    if (value.length < 2) return 'Le nom est trop court.';
    return null;
  }

  String? _validateEmail(String? v) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'Veuillez saisir votre adresse e-mail.';
    if (!_emailRegex.hasMatch(value)) {
      return "L'adresse e-mail n'est pas valide.";
    }
    return null;
  }

  String? _validateNewPassword(String? v) {
    final value = v ?? '';
    if (value.isEmpty) return 'Veuillez saisir un mot de passe.';
    if (value.length < 8) {
      return 'Le mot de passe doit contenir au moins 8 caractères.';
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Ajoutez au moins une lettre majuscule.';
    }
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'Ajoutez au moins une lettre minuscule.';
    }
    if (!RegExp(r'\d').hasMatch(value)) {
      return 'Ajoutez au moins un chiffre.';
    }
    return null;
  }

  String? _validateConfirm(String? v) {
    if ((v ?? '').isEmpty) return 'Veuillez confirmer votre mot de passe.';
    if (v != _password.text) return 'Les mots de passe ne correspondent pas.';
    return null;
  }

  /// Force du mot de passe: 0 a 4
  int _strength(String p) {
    var score = 0;
    if (p.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'[a-z]').hasMatch(p)) score++;
    if (RegExp(r'\d').hasMatch(p)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) score++;
    return score;
  }

  // ---------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------
  Future<void> _submit() async {
    if (_loading) return; // empêche les envois multiples
    FocusScope.of(context).unfocus();

    var valid = _formKey.currentState!.validate();
    if (!_isLogin && !_acceptedTerms) {
      _termsError =
          "Vous devez accepter les Conditions d'utilisation et la "
          'Politique de confidentialité.';
      valid = false;
    }
    if (!valid) {
      setState(() {});
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final auth = FirebaseAuth.instance;
      if (_isLogin) {
        await auth.signInWithEmailAndPassword(
            email: _email.text.trim(), password: _password.text);
      } else {
        final cred = await auth.createUserWithEmailAndPassword(
            email: _email.text.trim(), password: _password.text);
        await cred.user?.updateDisplayName(_name.text.trim());
        try {
          await cred.user?.sendEmailVerification();
        } catch (_) {
          // Le compte est créé: l'utilisateur pourra renvoyer l'e-mail
          // depuis l'écran de vérification.
        }
      }
      // AuthGate (en dessous) affichera la bonne page.
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = _message(e.code));
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Une erreur est survenue. Veuillez réessayer.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty || !_emailRegex.hasMatch(email)) {
      setState(() => _error =
          'Entrez une adresse e-mail valide pour réinitialiser le mot de passe.');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      setState(() => _error = null);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('E-mail de réinitialisation envoyé.')));
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = _message(e.code));
    }
  }

  void _toggleMode() {
    if (_loading) return;
    setState(() {
      _isLogin = !_isLogin;
      _error = null;
      _termsError = null;
    });
  }

  void _showLegal(String title, String body) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer')),
        ],
      ),
    );
  }

  String _message(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Un compte existe déjà avec cette adresse e-mail.';
      case 'invalid-email':
        return "L'adresse e-mail n'est pas valide.";
      case 'weak-password':
        return 'Le mot de passe est trop faible.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Adresse e-mail ou mot de passe incorrect.';
      case 'user-disabled':
        return 'Ce compte a été désactivé.';
      case 'too-many-requests':
        return 'Trop de tentatives. Veuillez réessayer plus tard.';
      case 'network-request-failed':
        return 'Pas de connexion internet. Vérifiez votre réseau.';
      case 'operation-not-allowed':
        return "L'inscription par e-mail n'est pas activée.";
      default:
        return 'Une erreur est survenue ($code).';
    }
  }

  // ---------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------
  InputDecoration _dec(String label, IconData icon,
      {Widget? suffix, String? helper}) {
    return InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 2,
      prefixIcon: Icon(icon, color: kInk),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.red)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.red, width: 1.5)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: kInk, width: 1.5)),
    );
  }

  Widget _eye(bool hidden, VoidCallback onTap) => IconButton(
        tooltip: hidden ? 'Afficher' : 'Masquer',
        icon: Icon(hidden
            ? Icons.visibility_off_outlined
            : Icons.visibility_outlined),
        onPressed: onTap,
      );

  Widget _strengthBar() {
    final score = _strength(_password.text);
    const labels = ['Très faible', 'Faible', 'Moyen', 'Bon', 'Fort'];
    const colors = [
      Colors.red,
      Colors.red,
      Colors.orange,
      Colors.lightGreen,
      Colors.green,
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (score + 0.0001) / 4,
                minHeight: 6,
                backgroundColor: kInk.withAlpha(25),
                valueColor: AlwaysStoppedAnimation(colors[score]),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(labels[score],
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors[score])),
        ],
      ),
    );
  }

  Widget _termsRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: _acceptedTerms,
              activeColor: kInk,
              onChanged: _loading
                  ? null
                  : (v) => setState(() {
                        _acceptedTerms = v ?? false;
                        if (_acceptedTerms) _termsError = null;
                      }),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text.rich(
                  TextSpan(
                    style: const TextStyle(
                        fontSize: 13, height: 1.4, color: kInk),
                    children: [
                      const TextSpan(text: "J'accepte les "),
                      TextSpan(
                        text: "Conditions d'utilisation",
                        recognizer: _termsTap,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline),
                      ),
                      const TextSpan(text: ' et la '),
                      TextSpan(
                        text: 'Politique de confidentialité',
                        recognizer: _privacyTap,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline),
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_termsError != null)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 2),
            child: Text(_termsError!,
                style: const TextStyle(color: Colors.red, fontSize: 12)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kCream,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: kInk,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_isLogin ? 'Bon retour !' : 'Créer un compte',
                    style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: kInk)),
                const SizedBox(height: 8),
                Text(
                    _isLogin
                        ? 'Connectez-vous pour continuer à apprendre.'
                        : 'Rejoignez Learnova Academy en quelques secondes.',
                    style: const TextStyle(color: kInk)),
                const SizedBox(height: 28),

                // Nom complet (inscription seulement)
                if (!_isLogin) ...[
                  TextFormField(
                    key: const ValueKey('name'),
                    controller: _name,
                    enabled: !_loading,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration:
                        _dec('Nom complet', Icons.person_outline),
                    validator: _validateName,
                  ),
                  const SizedBox(height: 14),
                ],

                // Adresse e-mail
                TextFormField(
                  key: const ValueKey('email'),
                  controller: _email,
                  enabled: !_loading,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: _dec('Adresse e-mail', Icons.mail_outline),
                  validator: _validateEmail,
                ),
                const SizedBox(height: 14),

                // Mot de passe
                TextFormField(
                  key: const ValueKey('password'),
                  controller: _password,
                  enabled: !_loading,
                  obscureText: _hidePassword,
                  textInputAction:
                      _isLogin ? TextInputAction.done : TextInputAction.next,
                  onChanged: (_) {
                    if (!_isLogin) setState(() {});
                  },
                  onFieldSubmitted: (_) {
                    if (_isLogin) _submit();
                  },
                  decoration: _dec(
                    'Mot de passe',
                    Icons.lock_outline,
                    helper: _isLogin
                        ? null
                        : '8 caractères minimum, avec majuscule, '
                            'minuscule et chiffre.',
                    suffix: _eye(_hidePassword,
                        () => setState(() => _hidePassword = !_hidePassword)),
                  ),
                  validator: _isLogin
                      ? (v) => (v == null || v.isEmpty)
                          ? 'Veuillez saisir votre mot de passe.'
                          : null
                      : _validateNewPassword,
                ),
                if (!_isLogin && _password.text.isNotEmpty) _strengthBar(),

                // Confirmer le mot de passe (inscription seulement)
                if (!_isLogin) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const ValueKey('confirm'),
                    controller: _confirm,
                    enabled: !_loading,
                    obscureText: _hideConfirm,
                    textInputAction: TextInputAction.done,
                    decoration: _dec(
                      'Confirmer le mot de passe',
                      Icons.lock_reset_outlined,
                      suffix: _eye(_hideConfirm,
                          () => setState(() => _hideConfirm = !_hideConfirm)),
                    ),
                    validator: _validateConfirm,
                  ),
                  const SizedBox(height: 8),
                  _termsRow(),
                ],

                if (_isLogin)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _loading ? null : _resetPassword,
                      child: const Text('Mot de passe oublié ?',
                          style: TextStyle(color: kInk)),
                    ),
                  ),

                // Erreur globale (Firebase, réseau...)
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withAlpha(25),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.error_outline,
                            color: Colors.red, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_error!,
                              style: const TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 22),

                // Bouton principal
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kInk,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: kInk.withAlpha(180),
                      disabledForegroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                    ),
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: Colors.white))
                        : Text(_isLogin ? 'Se connecter' : 'Créer mon compte',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 10),

                // Lien de bascule
                Center(
                  child: TextButton(
                    onPressed: _loading ? null : _toggleMode,
                    child: Text.rich(
                      TextSpan(
                        style: const TextStyle(color: kInk),
                        children: [
                          TextSpan(
                              text: _isLogin
                                  ? 'Pas encore de compte ? '
                                  : 'Vous avez déjà un compte ? '),
                          TextSpan(
                              text: _isLogin ? "S'inscrire" : 'Se connecter',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  decoration: TextDecoration.underline)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}