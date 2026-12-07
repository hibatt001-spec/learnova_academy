/// Configuration centrale de l'application.
///
/// L'adresse du serveur n'est plus écrite en dur dans le code. On la passe au
/// lancement :
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000
///   flutter build apk --dart-define=API_BASE_URL=https://api.learnova.tn
abstract final class AppConfig {
  /// 10.0.2.2 = localhost de l'ordinateur vu depuis l'émulateur Android.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static const String chatUrl = '$apiBaseUrl/chat';

  static const Duration requestTimeout = Duration(seconds: 60);

  /// Nombre maximum de messages envoyés comme historique (moins de données =
  /// réponse plus rapide et moins chère côté IA).
  static const int maxHistory = 10;
}
