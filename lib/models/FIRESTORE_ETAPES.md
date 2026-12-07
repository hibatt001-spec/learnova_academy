# Firestore : progression réelle de l'étudiant

## 1. Ajouter le package
    flutter pub add cloud_firestore
    flutter pub get

(Le 1er build Android va télécharger de nouvelles dépendances : sois sur une
bonne connexion. Si Gradle parle de `minSdkVersion`, mets `minSdk = 23` dans
`android/app/build.gradle(.kts)`.)

## 2. Copier les fichiers dans `lib/` (remplace les anciens)
data.dart, progress_service.dart (NOUVEAU), home_view.dart, home_tab.dart,
progress_view.dart, subjects_view.dart, path_view.dart, lesson_view.dart,
exercises_view.dart

## 3. Créer la base dans Firebase Console
Build > Firestore Database > Create database > mode **Production**,
région proche (ex: `eur3` ou `europe-west1`).

## 4. Publier les règles de sécurité
Console > Firestore > onglet **Rules** > colle le contenu de `firestore.rules`
> **Publish**. (Chaque utilisateur ne peut lire/écrire que son document
`users/{uid}`, et seulement avec un e-mail vérifié.)

## 5. Tester
    flutter analyze
    dart fix --apply
    flutter run --profile

Parcours de test :
1. Accueil > une matière > "Découverte" > **Terminer**  => l'étape devient verte
   et "Leçon" se débloque.
2. Va dans "Progrès" : Leçons = 1, Série = 1j, Temps d'étude, badge "Premier pas".
3. Ferme complètement l'app et rouvre-la : la progression est toujours là.
4. Coupe le Wi-Fi, termine une étape : l'écran se met à jour tout de suite
   et la sauvegarde part toute seule quand le réseau revient.
5. Console Firebase > Firestore > collection `users` : tu vois ton document.

## Structure du document `users/{uid}`
    stepsDone:    { maths: 2, physique: 1 }   // étapes terminées par matière (0..5)
    lessons:      3        quizzes:    1
    studySeconds: 1850     streak:     2
    lastStudyDay: "2026-11-28"
    todayDay:     "2026-11-28"   todayLessons: 1

## Règles du jeu implémentées
- On valide l'étape EN COURS seulement (les autres sont verrouillées).
- Exercices : il faut au moins la moitié de bonnes réponses pour valider.
- Rejouer une étape terminée ne compte que le temps d'étude et la série.
- Temps d'étude plafonné à 30 min par étape (écran oublié ouvert).
- Série (🔥) : +1 si tu as étudié hier, sinon repart à 1 ; affichée 0 si tu
  n'as pas étudié ni hier ni aujourd'hui.

## Vitesse
- UNE seule écoute Firestore (`ProgressService`) pour tous les écrans.
- Un seul document par utilisateur = une seule lecture.
- Écritures non bloquantes : l'interface ne dépend pas du réseau.

## Limite à connaître
La progression est calculée côté app : un utilisateur technique pourrait
modifier ses propres chiffres. Les règles bloquent déjà les valeurs absurdes
et l'accès aux autres comptes. Pour des classements ou certificats, il
faudra valider côté serveur (Cloud Functions).
