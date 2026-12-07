import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/decor.dart';
import '../../models/ui.dart';

/// Page "Se connecter" / "Créer mon compte".
class AuthView extends StatefulWidget {
  final bool isLogin;
  const AuthView({super.key, this.isLogin = true});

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
      "Ici, placez le texte de vos Conditions d'utilisation.";
  static const _privacyText =
      'Ici, placez le texte de votre Politique de confidentialité.';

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

  // ------------------------------------------------------------ Validation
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
    if (!RegExp(r'\d').hasMatch(value)) return 'Ajoutez au moins un chiffre.';
    return null;
  }

  String? _validateConfirm(String? v) {
    if ((v ?? '').isEmpty) return 'Veuillez confirmer votre mot de passe.';
    if (v != _password.text) return 'Les mots de passe ne correspondent pas.';
    return null;
  }

  int _strength(String p) {
    var score = 0;
    if (p.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'[a-z]').hasMatch(p)) score++;
    if (RegExp(r'\d').hasMatch(p)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) score++;
    return score;
  }

  // ------------------------------------------------------------ Actions
  Future<void> _submit() async {
    if (_loading) return; // empêche les envois multiples
    FocusScope.of(context).unfocus();

    var valid = _formKey.currentState!.validate();
    if (!_isLogin && !_acceptedTerms) {
      _termsError = "Vous devez accepter les Conditions d'utilisation et la "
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
          // L'utilisateur pourra renvoyer l'e-mail depuis l'écran suivant.
        }
      }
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
    if (!_emailRegex.hasMatch(email)) {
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

  // ------------------------------------------------------------ UI helpers
  Widget _card(Widget child) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
                color: kPrimary.withAlpha(35),
                blurRadius: 18,
                offset: const Offset(0, 6)),
          ],
        ),
        child: child,
      );

  Widget _input({
    Key? key,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String? Function(String?) validator,
    bool obscure = false,
    Widget? suffix,
    TextInputType? type,
    TextInputAction? action,
    TextCapitalization cap = TextCapitalization.none,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
  }) {
    const none = InputBorder.none;
    return _card(TextFormField(
      key: key,
      controller: controller,
      enabled: !_loading,
      obscureText: obscure,
      keyboardType: type,
      textInputAction: action,
      textCapitalization: cap,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      validator: validator,
      style: const TextStyle(color: kInk, fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: kPrimary.withAlpha(190)),
        prefixIcon: Icon(icon, color: kInk),
        suffixIcon: suffix,
        border: none,
        enabledBorder: none,
        focusedBorder: none,
        errorBorder: none,
        focusedErrorBorder: none,
        disabledBorder: none,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        errorStyle: const TextStyle(color: Color(0xFFC62828), height: 1.2),
      ),
    ));
  }

  Widget _eye(bool hidden, VoidCallback onTap) => IconButton(
        tooltip: hidden ? 'Afficher' : 'Masquer',
        icon: Icon(
            hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: kPrimary),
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
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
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
        ]),
        const SizedBox(height: 4),
        Text('8 caractères minimum, avec majuscule, minuscule et chiffre.',
            style: TextStyle(fontSize: 12, color: kInk.withAlpha(170))),
      ]),
    );
  }

  Widget _termsRow() {
    TextStyle link() => const TextStyle(
        fontWeight: FontWeight.w700, decoration: TextDecoration.underline);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Checkbox(
          value: _acceptedTerms,
          activeColor: kPrimary,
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
            child: Text.rich(TextSpan(
              style: const TextStyle(fontSize: 13, height: 1.4, color: kInk),
              children: [
                const TextSpan(text: "J'accepte les "),
                TextSpan(
                    text: "Conditions d'utilisation",
                    recognizer: _termsTap,
                    style: link()),
                const TextSpan(text: ' et la '),
                TextSpan(
                    text: 'Politique de confidentialité',
                    recognizer: _privacyTap,
                    style: link()),
                const TextSpan(text: '.'),
              ],
            )),
          ),
        ),
      ]),
      if (_termsError != null)
        Padding(
          padding: const EdgeInsets.only(left: 12, top: 2),
          child: Text(_termsError!,
              style: const TextStyle(color: Color(0xFFC62828), fontSize: 12)),
        ),
    ]);
  }

  Widget _switchCard() {
    return Material(
      color: kSoft.withAlpha(210),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: _loading ? null : _toggleMode,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(children: [
            Icon(_isLogin ? Icons.person_add_alt_1_outlined : Icons.login_rounded,
                color: kPrimary, size: 34),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        _isLogin
                            ? 'Pas encore de compte ?'
                            : 'Vous avez déjà un compte ?',
                        style: const TextStyle(color: kInk, fontSize: 15)),
                    Text(_isLogin ? "S'inscrire" : 'Se connecter',
                        style: const TextStyle(
                            color: kPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            decoration: TextDecoration.underline)),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _errorBox() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.withAlpha(25),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.error_outline, color: Color(0xFFC62828), size: 20),
          const SizedBox(width: 8),
          Expanded(
              child: Text(_error!,
                  style: const TextStyle(color: Color(0xFFC62828)))),
        ]),
      );

  // ------------------------------------------------------------ Google
  Future<void> _google() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await FirebaseAuth.instance.signInWithProvider(GoogleAuthProvider());
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on FirebaseAuthException catch (e) {
      debugPrint('GOOGLE ERROR: ${e.code} | ${e.message}');
      if (mounted) {
        setState(() => _error = e.code.contains('cancel')
            ? 'Connexion Google annulée (${e.code}).'
            : 'Google: ${e.code} - ${e.message}');
      }
    } catch (e) {
      debugPrint('GOOGLE ERROR: $e');
      if (mounted) setState(() => _error = 'Connexion Google impossible: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _orDivider() => Row(children: [
        Expanded(child: Divider(color: kInk.withAlpha(40))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('ou', style: TextStyle(color: kInk.withAlpha(150))),
        ),
        Expanded(child: Divider(color: kInk.withAlpha(40))),
      ]);

  Widget _googleButton() {
    return SoftCard(
      radius: 30,
      padding: const EdgeInsets.symmetric(vertical: 16),
      onTap: _loading ? null : _google,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('G',
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: Color(0xFF4285F4))),
        const SizedBox(width: 12),
        Text('Continuer avec Google',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _loading ? kInk.withAlpha(120) : kInk)),
      ]),
    );
  }

  // ------------------------------------------------------------ Build
  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    return Scaffold(
      backgroundColor: kCream,
      body: Stack(
        children: [
          const Positioned(top: 0, left: 0, right: 0, child: TopWave(height: 200)),
          if (_isLogin && !keyboardOpen) ...[
            const Positioned(
                bottom: 0, left: 0, right: 0, child: BottomWave(height: 190)),
            const Positioned(left: 4, bottom: 30, child: LeafCluster()),
            Positioned(
              right: 14,
              bottom: 34,
              child: SizedBox(
                width: 200,
                height: 130,
                child: Stack(children: [
                  Positioned(
                    left: 0,
                    top: 8,
                    child: Transform.rotate(
                      angle: -0.18,
                      child: Column(children: [
                        Text('Tu es capable',
                            style: scriptStyle(22, color: kInk)),
                        const Icon(Icons.favorite_border_rounded,
                            size: 16, color: kPrimary),
                      ]),
                    ),
                  ),
                  const Positioned(
                    right: 0,
                    bottom: 0,
                    child: Icon(
                      Icons.auto_stories_rounded,
                      size: 64,
                      color: kPrimary,
                    ),
                  ),
                ]),
              ),
            ),
          ],
          SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, color: kInk),
                      onPressed:
                          _loading ? null : () => Navigator.maybePop(context),
                    ),
                  ),
                  const Center(child: BrandHeader(logoHeight: 104)),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: _form(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _form() {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(clipBehavior: Clip.none, children: [
            Row(children: [
              Expanded(
                child: Text(_isLogin ? 'Bon retour !' : 'Créer un compte',
                    style: handStyle(36)),
              ),
              const Icon(Icons.favorite_border_rounded, color: kPrimary),
            ]),
            const Positioned(left: -22, top: -16, child: Sparks()),
          ]),
          const SizedBox(height: 4),
          Text(
              _isLogin
                  ? 'Connectez-vous pour continuer à apprendre.'
                  : 'Rejoignez Learnova Academy en quelques secondes.',
              style: const TextStyle(fontSize: 15, color: kInk)),
          const SizedBox(height: 22),

          if (!_isLogin) ...[
            _input(
              key: const ValueKey('name'),
              controller: _name,
              label: 'Nom complet',
              icon: Icons.person_outline,
              cap: TextCapitalization.words,
              action: TextInputAction.next,
              validator: _validateName,
            ),
            const SizedBox(height: 14),
          ],

          _input(
            key: const ValueKey('email'),
            controller: _email,
            label: 'Adresse e-mail',
            icon: Icons.mail_outline_rounded,
            type: TextInputType.emailAddress,
            action: TextInputAction.next,
            suffix: const Icon(Icons.alternate_email, color: kPrimary),
            validator: _validateEmail,
          ),
          const SizedBox(height: 14),

          _input(
            key: const ValueKey('password'),
            controller: _password,
            label: 'Mot de passe',
            icon: Icons.lock_outline_rounded,
            obscure: _hidePassword,
            action: _isLogin ? TextInputAction.done : TextInputAction.next,
            onChanged: (_) {
              if (!_isLogin) setState(() {});
            },
            onSubmitted: (_) {
              if (_isLogin) _submit();
            },
            suffix: _eye(_hidePassword,
                () => setState(() => _hidePassword = !_hidePassword)),
            validator: _isLogin
                ? (v) => (v == null || v.isEmpty)
                    ? 'Veuillez saisir votre mot de passe.'
                    : null
                : _validateNewPassword,
          ),
          if (!_isLogin && _password.text.isNotEmpty) _strengthBar(),

          if (!_isLogin) ...[
            const SizedBox(height: 14),
            _input(
              key: const ValueKey('confirm'),
              controller: _confirm,
              label: 'Confirmer le mot de passe',
              icon: Icons.lock_reset_outlined,
              obscure: _hideConfirm,
              action: TextInputAction.done,
              suffix: _eye(_hideConfirm,
                  () => setState(() => _hideConfirm = !_hideConfirm)),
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
                    style: TextStyle(
                        color: kPrimary, fontWeight: FontWeight.w600)),
              ),
            ),

          if (_error != null) ...[
            const SizedBox(height: 8),
            _errorBox(),
          ],
          const SizedBox(height: 18),

          GradientButton(
            label: _isLogin ? 'Se connecter' : 'Créer mon compte',
            loading: _loading,
            onTap: _loading ? null : _submit,
          ),
          const SizedBox(height: 16),
          _orDivider(),
          const SizedBox(height: 16),
          _googleButton(),
          const SizedBox(height: 18),
          _switchCard(),
        ],
      ),
    );
  }
}