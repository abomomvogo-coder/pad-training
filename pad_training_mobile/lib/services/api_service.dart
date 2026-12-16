import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pad_training_mobile/config/api_config.dart';
import 'package:pad_training_mobile/models/evaluation.dart';
import 'package:pad_training_mobile/models/justification.dart';
import 'package:pad_training_mobile/models/participant_statut.dart';
import 'package:pad_training_mobile/models/rapport.dart';
import 'package:pad_training_mobile/models/session_formation.dart';
import 'package:pad_training_mobile/models/statut_presence.dart';
import 'package:pad_training_mobile/models/tableau_bord.dart';

/// Une erreur venant du serveur, avec un message lisible.
class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Le seul objet de l'application qui parle au backend.
class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _injoignable =
      'Serveur injoignable. Vérifiez votre connexion et l\'adresse du serveur.';

  /// Ouvre une session grâce à sa clé (reçue par mail).
  Future<SessionFormation> ouvrirSession(String cle) async {
    final json = await _envoyer('GET', '/sessions/$cle');
    return SessionFormation.fromJson(json as Map<String, dynamic>);
  }

  /// Charge tout ce qu'affiche le tableau de bord.
  Future<TableauBord> chargerTableauBord(String cle) async {
    final json = await _envoyer('GET', '/sessions/$cle/tableau-de-bord');
    return TableauBord.fromJson(json as Map<String, dynamic>);
  }

  /// Charge la liste des participants avec leur statut.
  Future<List<ParticipantStatut>> chargerPresences(String cle) async {
    final json = await _envoyer('GET', '/sessions/$cle/presences') as List<dynamic>;
    return json
        .map((element) => ParticipantStatut.fromJson(element as Map<String, dynamic>))
        .toList();
  }

  /// Enregistre d'un coup les statuts choisis (numéro de présence → statut).
  Future<List<ParticipantStatut>> enregistrerPresences(
    String cle,
    Map<int, StatutPresence> statuts,
  ) async {
    final corps = {
      'statuts': [
        for (final entree in statuts.entries)
          {'presence_id': entree.key, 'statut': entree.value.valeur},
      ],
    };
    final json = await _envoyer('PUT', '/sessions/$cle/presences', corps) as List<dynamic>;
    return json
        .map((element) => ParticipantStatut.fromJson(element as Map<String, dynamic>))
        .toList();
  }

  /// Clôture la session.
  Future<void> cloturerSession(String cle) async {
    await _envoyer('POST', '/sessions/$cle/cloture');
  }

  /// Envoie la fiche d'évaluation aux présents et partiels qui n'ont pas répondu.
  /// Renvoie le nombre de mails envoyés.
  Future<int> envoyerFichesEvaluation(String cle) async {
    final json = await _envoyer('POST', '/sessions/$cle/demandes/evaluations') as List<dynamic>;
    return json.length;
  }

  /// Demande une justification aux partiels et absents qui n'ont pas répondu.
  /// Renvoie le nombre de mails envoyés.
  Future<int> demanderJustifications(String cle) async {
    final json = await _envoyer('POST', '/sessions/$cle/demandes/justifications') as List<dynamic>;
    return json.length;
  }

  /// Charge les justifications des partiels et des absents.
  Future<List<Justification>> chargerJustifications(String cle) async {
    final json = await _envoyer('GET', '/sessions/$cle/justifications') as List<dynamic>;
    return json
        .map((element) => Justification.fromJson(element as Map<String, dynamic>))
        .toList();
  }

  /// Charge les commentaires des participants.
  Future<EvaluationsResume> chargerEvaluations(String cle) async {
    final json = await _envoyer('GET', '/sessions/$cle/evaluations');
    return EvaluationsResume.fromJson(json as Map<String, dynamic>);
  }

  /// Charge le rapport du superviseur.
  Future<Rapport> chargerRapport(String cle) async {
    final json = await _envoyer('GET', '/sessions/$cle/rapport');
    return Rapport.fromJson(json as Map<String, dynamic>);
  }

  /// Enregistre le rapport (brouillon, ou version finale si [finalise] vaut true).
  Future<Rapport> enregistrerRapport({
    required String cle,
    required String deroulement,
    required String pointsForts,
    required String difficultes,
    required String recommandations,
    required bool finalise,
  }) async {
    final json = await _envoyer('PUT', '/sessions/$cle/rapport', {
      'deroulement': deroulement,
      'points_forts': pointsForts,
      'difficultes': difficultes,
      'recommandations': recommandations,
      'finalise': finalise,
    });
    return Rapport.fromJson(json as Map<String, dynamic>);
  }

  /// L'adresse du rapport PDF à télécharger.
  Uri lienRapportPdf(String cle) => Uri.parse('${ApiConfig.baseUrl}/sessions/$cle/rapport/pdf');

  /// Envoie une requête au backend et renvoie la réponse décodée.
  Future<dynamic> _envoyer(String methode, String chemin, [Map<String, dynamic>? corps]) async {
    final requete = http.Request(methode, Uri.parse('${ApiConfig.baseUrl}$chemin'));
    if (corps != null) {
      requete.headers['Content-Type'] = 'application/json';
      requete.body = jsonEncode(corps);
    }
    try {
      final flux = await _client.send(requete).timeout(ApiConfig.delai);
      final reponse = await http.Response.fromStream(flux);
      return _lireReponse(reponse);
    } on http.ClientException {
      throw const ApiException(_injoignable);
    } on TimeoutException {
      throw const ApiException(_injoignable);
    }
  }

  dynamic _lireReponse(http.Response reponse) {
    final dynamic contenu;
    try {
      contenu = jsonDecode(utf8.decode(reponse.bodyBytes));
    } on FormatException {
      throw ApiException('Réponse illisible du serveur (${reponse.statusCode}).');
    }
    if (reponse.statusCode >= 200 && reponse.statusCode < 300) {
      return contenu;
    }
    final detail = contenu is Map<String, dynamic> ? contenu['detail'] : null;
    throw ApiException(
      detail is String ? detail : 'Erreur du serveur (${reponse.statusCode}).',
    );
  }
}