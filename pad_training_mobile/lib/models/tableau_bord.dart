import 'package:pad_training_mobile/models/bilan.dart';
import 'package:pad_training_mobile/models/session_formation.dart';

/// Où en est le rapport de la session.
enum EtatRapport {
  nonRedige('non_redige', 'Non rédigé'),
  brouillon('brouillon', 'Brouillon'),
  finalise('finalise', 'Finalisé');

  const EtatRapport(this.valeur, this.libelle);

  final String valeur;
  final String libelle;

  static EtatRapport fromJson(String valeur) {
    return EtatRapport.values.firstWhere(
      (etat) => etat.valeur == valeur,
      orElse: () => EtatRapport.nonRedige,
    );
  }
}

/// Tout ce que le tableau de bord affiche pour une session.
class TableauBord {
  const TableauBord({
    required this.session,
    required this.bilan,
    required this.evaluables,
    required this.evaluationsRecues,
    required this.aJustifier,
    required this.justificationsRecues,
    required this.evaluationsEnAttente,
    required this.justificationsEnAttente,
    required this.rapport,
  });

  factory TableauBord.fromJson(Map<String, dynamic> json) {
    return TableauBord(
      session: SessionFormation.fromJson(json['session'] as Map<String, dynamic>),
      bilan: Bilan.fromJson(json['bilan'] as Map<String, dynamic>),
      evaluables: json['evaluables'] as int,
      evaluationsRecues: json['evaluations_recues'] as int,
      aJustifier: json['a_justifier'] as int,
      justificationsRecues: json['justifications_recues'] as int,
      evaluationsEnAttente: json['evaluations_en_attente'] as int,
      justificationsEnAttente: json['justifications_en_attente'] as int,
      rapport: EtatRapport.fromJson(json['rapport'] as String),
    );
  }

  final SessionFormation session;
  final Bilan bilan;

  /// Présents et partiels : ceux qui reçoivent la fiche d'évaluation.
  final int evaluables;
  final int evaluationsRecues;

  /// Partiels et absents : ceux qui doivent justifier.
  final int aJustifier;
  final int justificationsRecues;

  final int evaluationsEnAttente;
  final int justificationsEnAttente;
  final EtatRapport rapport;
}