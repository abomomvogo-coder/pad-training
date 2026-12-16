/// Les réglages de connexion au backend.
class ApiConfig {
  ApiConfig._();

  /// L'adresse de l'API FastAPI (lancée avec uvicorn sur l'ordinateur).
  /// 172.20.10.8 est l'adresse IP de l'ordinateur sur le partage de connexion.
  /// Si l'ordinateur change de réseau, retrouver son adresse avec la commande ipconfig.
  static const String baseUrl = 'http://172.20.10.8:8000/api/v1';

  /// Temps maximum d'attente d'une réponse du serveur.
  static const Duration delai = Duration(seconds: 15);
}