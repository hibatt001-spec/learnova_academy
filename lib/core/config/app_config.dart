/// Configuration centrale de l'application.
///
/// L'adresse du serveur n'est plus écrite en dur dans le code. On la passe au
/// lancement :
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8010
///   flutter build apk --dart-define=API_BASE_URL=https://api.learnova.tn
///
/// Le serveur est celui de `projet_svt/` (FastAPI + Gemini), lancé avec
/// `lancer.bat` (port 8010).
abstract final class AppConfig {
  /// 10.0.2.2 = localhost de l'ordinateur vu depuis l'émulateur Android.
  /// Sur un vrai téléphone : mettre l'IP du PC (même Wi-Fi) avec --dart-define.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8010',
  );

  /// Chat d'aide de Liyo : POST {seance, question, historique} -> {reponse}
  static const String aideUrl = '$apiBaseUrl/aide';

  /// Séance utilisée par Liyo quand il n'est pas ouvert depuis une leçon
  /// (onglet "Liyo AI"). Elle sert de contexte ; le serveur cherche aussi
  /// dans tout le programme, donc Liyo répond à des questions plus larges.
  static const String defaultSeance = '1.1';

  static const Duration requestTimeout = Duration(seconds: 60);

  /// Nombre maximum de messages envoyés comme historique (moins de données =
  /// réponse plus rapide et moins chère côté IA).
  static const int maxHistory = 10;
}
