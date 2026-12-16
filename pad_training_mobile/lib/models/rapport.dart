import 'package:pad_training_mobile/models/tableau_bord.dart';

/// Le rapport rédigé par le superviseur à la fin de la session.
class Rapport {
  const Rapport({
    required this.etat,
    required this.deroulement,
    required this.pointsForts,
    required this.difficultes,
    required this.recommandations,
    required this.dateMaj,
  });

  factory Rapport.fromJson(Map<String, dynamic> json) {
    final dateMaj = json['date_maj'] as String?;
    return Rapport(
      etat: EtatRapport.fromJson(json['etat'] as String),
      deroulement: json['deroulement'] as String,
      pointsForts: json['points_forts'] as String,
      difficultes: json['difficultes'] as String,
      recommandations: json['recommandations'] as String,
      dateMaj: dateMaj == null ? null : DateTime.parse(dateMaj).toLocal(),
    );
  }

  final EtatRapport etat;
  final String deroulement;
  final String pointsForts;
  final String difficultes;
  final String recommandations;
  final DateTime? dateMaj;
}