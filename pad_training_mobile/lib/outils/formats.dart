/// Petits outils pour afficher les dates en français.
class Formats {
  Formats._();

  static const List<String> _jours = [
    'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche',
  ];

  static const List<String> _mois = [
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
    'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
  ];

  static String _deuxChiffres(int nombre) => nombre.toString().padLeft(2, '0');

  /// 07/12/2026
  static String date(DateTime date) {
    return '${_deuxChiffres(date.day)}/${_deuxChiffres(date.month)}/${date.year}';
  }

  /// Mercredi 16 décembre 2026
  static String dateLongue(DateTime date) {
    return '${_jours[date.weekday - 1]} ${date.day} ${_mois[date.month - 1]} ${date.year}';
  }

  /// 16/12/2026 à 09:30
  static String dateHeure(DateTime date) {
    return '${Formats.date(date)} à ${_deuxChiffres(date.hour)}:${_deuxChiffres(date.minute)}';
  }

  /// "09:00:00" (reçu du serveur) devient "09:00".
  static String heure(String heure) {
    return heure.length >= 5 ? heure.substring(0, 5) : heure;
  }

  /// Transforme une date en texte "2026-12-16" pour le serveur.
  static String versJson(DateTime date) {
    return '${date.year}-${_deuxChiffres(date.month)}-${_deuxChiffres(date.day)}';
  }
}