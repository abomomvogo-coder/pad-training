import 'package:flutter/material.dart';
import 'package:pad_training_mobile/models/session_formation.dart';
import 'package:pad_training_mobile/theme/theme_pad.dart';

/// Une session dans la liste « Mes sessions ».
class CarteSession extends StatelessWidget {
  const CarteSession({required this.session, required this.onTap, super.key});

  final SessionFormation session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (fond, texte) = switch (session.libelleEtat) {
      'Terminée' => (CouleursPad.fond, CouleursPad.texteDoux),
      'À venir' => (const Color(0xFFE8F0FE), CouleursPad.bleu),
      _ => (CouleursPad.presentFond, CouleursPad.presentTexte),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: CouleursPad.ombre,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: fond,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            session.libelleEtat,
                            style: TextStyle(color: texte, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          session.titre,
                          style: const TextStyle(
                            color: CouleursPad.texte,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _ligne(Icons.calendar_today_outlined, '${session.periode}  ·  ${session.horaires}'),
                        if (session.lieu.isNotEmpty) _ligne(Icons.place_outlined, session.lieu),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: CouleursPad.texteDoux),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ligne(IconData icone, String texte) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icone, size: 15, color: CouleursPad.texteDoux),
          const SizedBox(width: 6),
          Expanded(
            child: Text(texte, style: const TextStyle(color: CouleursPad.texteDoux, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}