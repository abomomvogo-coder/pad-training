/// Le statut d'un participant, choisi par le superviseur.
enum StatutPresence {
  present('present', 'Présent'),
  partiel('partiel', 'Partiel'),
  absent('absent', 'Absent');

  const StatutPresence(this.valeur, this.libelle);

  /// La valeur échangée avec le backend.
  final String valeur;

  /// Le texte affiché au superviseur.
  final String libelle;

  /// Renvoie null quand la présence n'est pas encore renseignée.
  static StatutPresence? fromJson(String? valeur) {
    for (final statut in StatutPresence.values) {
      if (statut.valeur == valeur) {
        return statut;
      }
    }
    return null;
  }
}