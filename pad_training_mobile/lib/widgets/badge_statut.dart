import 'package:flutter/material.dart';
import 'package:pad_training_mobile/models/statut_presence.dart';
import 'package:pad_training_mobile/theme/theme_pad.dart';

/// La pastille colorée qui montre le statut d'un participant.
class BadgeStatut extends StatelessWidget {
  const BadgeStatut({required this.statut, super.key});

  /// null = présence pas encore renseignée.
  final StatutPresence? statut;

  @override
  Widget build(BuildContext context) {
    final (fond, texte, libelle) = switch (statut) {
      StatutPresence.present => (CouleursPad.presentFond, CouleursPad.presentTexte, 'Présent'),
      StatutPresence.partiel => (CouleursPad.partielFond, CouleursPad.partielTexte, 'Partiel'),
      StatutPresence.absent => (CouleursPad.absentFond, CouleursPad.absentTexte, 'Absent'),
      null => (CouleursPad.fond, CouleursPad.texteDoux, 'À renseigner'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(20)),
      child: Text(
        libelle,
        style: TextStyle(color: texte, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}