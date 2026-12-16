/// Le commentaire d'un participant sur la formation (fiche d'évaluation).
class Evaluation {
  const Evaluation({
    required this.id,
    required this.presenceId,
    required this.nom,
    required this.prenom,
    required this.commentaire,
  });

  factory Evaluation.fromJson(Map<String, dynamic> json) {
    return Evaluation(
      id: json['id'] as int,
      presenceId: json['presence_id'] as int,
      nom: json['nom'] as String,
      prenom: json['prenom'] as String,
      commentaire: json['commentaire'] as String,
    );
  }

  final int id;
  final int presenceId;
  final String nom;
  final String prenom;
  final String commentaire;

  String get nomComplet => '$prenom $nom';
}

/// Tous les commentaires reçus pour une session.
class EvaluationsResume {
  const EvaluationsResume({
    required this.nombre,
    required this.evaluations,
  });

  factory EvaluationsResume.fromJson(Map<String, dynamic> json) {
    return EvaluationsResume(
      nombre: json['nombre'] as int,
      evaluations: (json['evaluations'] as List<dynamic>)
          .map((element) => Evaluation.fromJson(element as Map<String, dynamic>))
          .toList(),
    );
  }

  final int nombre;
  final List<Evaluation> evaluations;
}