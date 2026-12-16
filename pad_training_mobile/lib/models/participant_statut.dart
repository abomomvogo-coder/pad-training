import 'package:pad_training_mobile/models/statut_presence.dart';

/// Un participant inscrit à la session, avec son statut de présence.
class ParticipantStatut {
  const ParticipantStatut({
    required this.presenceId,
    required this.nom,
    required this.prenom,
    required this.matricule,
    required this.service,
    required this.statut,
    required this.justifie,
    required this.evalue,
  });

  factory ParticipantStatut.fromJson(Map<String, dynamic> json) {
    return ParticipantStatut(
      presenceId: json['presence_id'] as int,
      nom: json['nom'] as String,
      prenom: json['prenom'] as String,
      matricule: json['matricule'] as String,
      service: json['service'] as String? ?? '',
      statut: StatutPresence.fromJson(json['statut'] as String?),
      justifie: json['justifie'] as bool? ?? false,
      evalue: json['evalue'] as bool? ?? false,
    );
  }

  final int presenceId;
  final String nom;
  final String prenom;
  final String matricule;
  final String service;

  /// null tant que le superviseur n'a pas renseigné la présence.
  final StatutPresence? statut;
  final bool justifie;
  final bool evalue;

  String get nomComplet => '$nom $prenom';

  String get initiales {
    final premiere = prenom.isEmpty ? '' : prenom[0];
    final seconde = nom.isEmpty ? '' : nom[0];
    return (premiere + seconde).toUpperCase();
  }

  /// "PAD003 · DEX"
  String get details => service.isEmpty ? matricule : '$matricule · $service';
}