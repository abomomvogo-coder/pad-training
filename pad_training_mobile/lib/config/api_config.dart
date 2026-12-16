/// Les réglages de connexion au backend.
class ApiConfig {
  ApiConfig._();

  /// L'adresse de l'API FastAPI (lancée avec uvicorn sur l'ordinateur).
  ///
  /// Elle se choisit au lancement, sans toucher au code :
  ///   flutter run --dart-define=API_URL=http://192.168.1.20:8000/api/v1
  /// Sans --dart-define, on garde l'adresse du partage de connexion (172.20.10.8).
  /// Pour retrouver l'adresse IP de l'ordinateur : commande ipconfig.
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://172.20.10.8:8000/api/v1',
  );

  /// Temps maximum d'attente d'une réponse du serveur.
  static const Duration delai = Duration(seconds: 15);
}