import 'package:pad_training_mobile/models/statut_presence.dart';

/// Une justification envoyée par un participant partiel ou absent.
class Justification {
  const Justification({
    required this.id,
    required this.presenceId,
    required this.nom,
    required this.prenom,
    required this.statut,
    required this.motif,
  });

  factory Justification.fromJson(Map<String, dynamic> json) {
    return Justification(
      id: json['id'] as int,
      presenceId: json['presence_id'] as int,
      nom: json['nom'] as String,
      prenom: json['prenom'] as String,
      statut: StatutPresence.fromJson(json['statut'] as String?) ?? StatutPresence.absent,
      motif: json['motif'] as String,
    );
  }

  final int id;
  final int presenceId;
  final String nom;
  final String prenom;
  final StatutPresence statut;
  final String motif;

  String get nomComplet => '$prenom $nom';
}