import 'dart:convert';

import 'package:pad_training_mobile/models/session_formation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Garde sur le téléphone la liste des sessions ajoutées par le superviseur.
class StockageSessions {
  static const String _cle = 'mes_sessions';

  /// Les sessions enregistrées, la plus récente en premier.
  Future<List<SessionFormation>> lister() async {
    final preferences = await SharedPreferences.getInstance();
    final textes = preferences.getStringList(_cle) ?? [];
    final sessions = textes
        .map((texte) => SessionFormation.fromJson(jsonDecode(texte) as Map<String, dynamic>))
        .toList();
    sessions.sort((a, b) => b.dateDebut.compareTo(a.dateDebut));
    return sessions;
  }

  /// Ajoute une session, ou la met à jour si elle existe déjà.
  Future<void> enregistrer(SessionFormation session) async {
    final sessions = await lister();
    sessions.removeWhere((existante) => existante.cle == session.cle);
    sessions.add(session);
    await _sauver(sessions);
  }

  /// Retire une session du téléphone (rien n'est supprimé sur le serveur).
  Future<void> retirer(String cle) async {
    final sessions = await lister();
    sessions.removeWhere((session) => session.cle == cle);
    await _sauver(sessions);
  }

  Future<void> _sauver(List<SessionFormation> sessions) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      _cle,
      sessions.map((session) => jsonEncode(session.toJson())).toList(),
    );
  }
}