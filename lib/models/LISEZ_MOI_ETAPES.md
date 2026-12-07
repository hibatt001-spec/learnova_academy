# Étapes à faire dans ton projet (après avoir copié les fichiers)

## 1. Copier les fichiers
- Les fichiers `.dart` vont dans `lib/` (remplace les anciens).
- `app_config.dart` est NOUVEAU (dans `lib/`).
- `analysis_options.yaml` va à la racine du projet.
- Supprime tous les fichiers `... - Copie.dart`.

## 2. Corriger automatiquement le reste du code
Dans le terminal, à la racine du projet :

    flutter pub add flutter_lints --dev
    dart fix --apply
    flutter analyze

`dart fix --apply` corrige seul : `Key? key` -> `super.key`, `withOpacity` ->
`withValues`, ajoute les `const` manquants dans les fichiers que je n'ai pas
réécrits (auth_view, home_tab, profile_view, about_view, path_view...).

## 3. Lancer l'app avec l'adresse du serveur Liyo
    flutter run --dart-define=API_BASE_URL=http://10.211.2.25:8000

En production (HTTPS obligatoire) :
    flutter build apk --release --dart-define=API_BASE_URL=https://ton-domaine.com

## 4. Android (android/app/src/main/AndroidManifest.xml)
Ajouter avant `<application>` :
    <uses-permission android:name="android.permission.INTERNET"/>

Pour tester en HTTP (développement seulement), dans `android/app/src/debug/AndroidManifest.xml`,
sur la balise `<application>` : `android:usesCleartextTraffic="true"`
(ne le mets PAS dans la version release).

## 5. Serveur Liyo (backend)
L'app envoie maintenant `Authorization: Bearer <jeton Firebase>`.
Le serveur doit vérifier ce jeton (Firebase Admin SDK) et refuser les appels sans jeton valide.

## 6. Firebase
- Activer App Check (Firebase Console).
- Restreindre les clés API (Google Cloud Console > Identifiants).

## 7. Vitesse : build final
Toujours tester la vitesse en mode profile/release (pas debug) :
    flutter run --profile
    flutter build apk --release --split-per-abi

Polices : `google_fonts` télécharge les polices (Kalam, Caveat) au 1er lancement.
Pour un démarrage plus rapide et hors-ligne, télécharge-les, mets-les dans
`assets/fonts/` et déclare-les dans pubspec.yaml.

## 8. onboarding_item.dart (non utilisé pour l'instant)
Il redéfinit kPrimary / kTeal (conflit avec colors.dart). Quand tu l'utilises :
supprime ses 4 lignes `const k...`, ajoute `import 'colors.dart';` et remplace
`kNavy` par `kInk`, `kBg` par `kCream`.
