import 'package:pad_training_mobile/models/statut_presence.dart';
import 'package:pad_training_mobile/outils/formats.dart';

/// Un participant inscrit à la session, avec son statut de présence.
class ParticipantStatut {
  const ParticipantStatut({
    required this.presenceId,
    required this.nom,
    required this.prenom,
    required this.matricule,
    required this.service,
    required this.statut,
    required this.heureArrivee,
    required this.heureDepart,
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
      heureArrivee: _heure(json['heure_arrivee']),
      heureDepart: _heure(json['heure_depart']),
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

  /// "09:40" ou null (BF-05 : utile pour les partiellement présents).
  final String? heureArrivee;
  final String? heureDepart;
  final bool justifie;
  final bool evalue;

  String get nomComplet => '$nom $prenom';

  String get initiales {
    final premiere = prenom.isEmpty ? '' : prenom[0];
    final seconde = nom.isEmpty ? '' : nom[0];
    return (premiere + seconde).toUpperCase();
  }

  static String? _heure(dynamic valeur) => valeur is String ? Formats.heure(valeur) : null;

  /// "Arrivé à 09:40 · parti à 11:15", ou null si aucune heure n'est connue.
  String? get horaires {
    final morceaux = [
      if (heureArrivee != null) 'Arrivé à $heureArrivee',
      if (heureDepart != null) 'parti à $heureDepart',
    ];
    return morceaux.isEmpty ? null : morceaux.join(' · ');
  }

  /// "PAD003 · DEX"
  String get details => service.isEmpty ? matricule : '$matricule · $service';
}