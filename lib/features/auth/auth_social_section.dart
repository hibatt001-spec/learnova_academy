import 'package:flutter/material.dart';
import '../../core/theme/colors.dart'; // تأكد أن المسار يوافق ملفات مشروعك

class AuthSocialSection extends StatelessWidget {
  final bool isLogin;
  final bool loading;
  final bool rememberMe;
  final ValueChanged<bool?> onRememberMeChanged;
  final VoidCallback onForgotPassword;
  final VoidCallback onGoogleSignIn;
  final VoidCallback onAppleSignIn;

  const AuthSocialSection({
    super.key,
    required this.isLogin,
    required this.loading,
    required this.rememberMe,
    required this.onRememberMeChanged,
    required this.onForgotPassword,
    required this.onGoogleSignIn,
    required this.onAppleSignIn,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 1. خانة "Se souvenir de moi" و "Mot de passe oublié ?"
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded( // <--- أضفنا Expanded هنا لكي يأخذ المساحة المتاحة ويتجنب الخروج
              child: Row(
                children: [
                  Checkbox(
                    value: rememberMe,
                    activeColor: kPrimary,
                    onChanged: loading ? null : onRememberMeChanged,
                  ),
                  const Flexible( // <--- لكي ينزل النص للأسفل إذا لم تكف المساحة
                    child: Text(
                      'Se souvenir de moi',
                      style: TextStyle(fontSize: 13, color: kInk), // صغرنا الخط قليلاً من 14 إلى 13
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            if (isLogin)
              TextButton(
                onPressed: loading ? null : onForgotPassword,
                child: const Text('Mot de passe oublié ?',
                    style: TextStyle(color: kPrimary, fontWeight: FontWeight.w600)),
              ),
          ],
        ),
        const SizedBox(height: 14),

        // 2. الفاصل "ou" (أو)
        Row(
          children: [
            Expanded(child: Divider(color: kPrimary.withAlpha(50), thickness: 1)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('ou', style: TextStyle(color: kInk.withAlpha(150), fontWeight: FontWeight.w500)),
            ),
            Expanded(child: Divider(color: kPrimary.withAlpha(50), thickness: 1)),
          ],
        ),
        const SizedBox(height: 14),

        // 3. زر "Continuer avec Google"
        _socialButton(
          label: 'Continuer avec Google',
          icon: const Icon(Icons.g_mobiledata, size: 30, color: Colors.red),
          onTap: onGoogleSignIn,
          loading: loading,
        ),
        const SizedBox(height: 12),

        // 4. زر "Continuer avec Apple"
        _socialButton(
          label: 'Continuer avec Apple',
          icon: const Icon(Icons.apple, size: 24, color: Colors.black),
          onTap: onAppleSignIn,
          loading: loading,
        ),
      ],
    );
  }

  Widget _socialButton({
    required String label,
    required Widget icon,
    required VoidCallback onTap,
    required bool loading,
  }) {
    return Container(
      height: 55,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: kPrimary.withAlpha(30),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: loading ? null : onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(
                  color: kInk,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}