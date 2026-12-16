import 'package:pad_training_mobile/outils/formats.dart';

/// L'état d'une session : en cours ou clôturée.
enum EtatSession {
  enCours('en_cours'),
  terminee('terminee');

  const EtatSession(this.valeur);

  final String valeur;

  static EtatSession fromJson(String valeur) {
    return valeur == 'terminee' ? EtatSession.terminee : EtatSession.enCours;
  }
}

/// Une session de formation, telle que le superviseur la voit.
class SessionFormation {
  const SessionFormation({
    required this.cle,
    required this.titre,
    required this.lieu,
    required this.dateDebut,
    required this.dateFin,
    required this.heureDebut,
    required this.heureFin,
    required this.etat,
    required this.superviseur,
  });

  factory SessionFormation.fromJson(Map<String, dynamic> json) {
    final dateFin = json['date_fin'] as String?;
    return SessionFormation(
      cle: json['cle'] as String,
      titre: json['titre'] as String,
      lieu: json['lieu'] as String? ?? '',
      dateDebut: DateTime.parse(json['date_session'] as String),
      dateFin: dateFin == null ? null : DateTime.parse(dateFin),
      heureDebut: Formats.heure(json['heure_debut'] as String),
      heureFin: Formats.heure(json['heure_fin'] as String),
      etat: EtatSession.fromJson(json['etat'] as String),
      superviseur: json['superviseur'] as String?,
    );
  }

  final String cle;
  final String titre;
  final String lieu;
  final DateTime dateDebut;
  final DateTime? dateFin;
  final String heureDebut;
  final String heureFin;
  final EtatSession etat;
  final String? superviseur;

  /// Pour garder la session sur le téléphone (même format que le serveur).
  Map<String, dynamic> toJson() {
    return {
      'cle': cle,
      'titre': titre,
      'lieu': lieu,
      'date_session': Formats.versJson(dateDebut),
      'date_fin': dateFin == null ? null : Formats.versJson(dateFin!),
      'heure_debut': heureDebut,
      'heure_fin': heureFin,
      'etat': etat.valeur,
      'superviseur': superviseur,
    };
  }

  bool get estTerminee => etat == EtatSession.terminee;

  /// "07/12/2026" ou "16/12/2026 → 17/12/2026"
  String get periode {
    if (dateFin == null || dateFin == dateDebut) {
      return Formats.date(dateDebut);
    }
    return '${Formats.date(dateDebut)} → ${Formats.date(dateFin!)}';
  }

  /// "09:00 – 12:00"
  String get horaires => '$heureDebut – $heureFin';

  /// "Terminée", "À venir" ou "En cours" (selon l'état et la date du jour).
  String get libelleEtat {
    if (estTerminee) {
      return 'Terminée';
    }
    final maintenant = DateTime.now();
    final aujourdhui = DateTime(maintenant.year, maintenant.month, maintenant.day);
    if (dateDebut.isAfter(aujourdhui)) {
      return 'À venir';
    }
    return 'En cours';
  }
}