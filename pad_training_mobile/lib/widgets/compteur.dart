import 'package:flutter/material.dart';
import 'package:pad_training_mobile/theme/theme_pad.dart';

/// Une petite case avec un nombre et son libellé (Inscrits, Présents...).
class Compteur extends StatelessWidget {
  const Compteur({required this.valeur, required this.libelle, required this.couleur, super.key});

  final int valeur;
  final String libelle;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: CouleursPad.ombre,
        ),
        child: Column(
          children: [
            Text(
              '$valeur',
              style: TextStyle(color: couleur, fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              libelle,
              style: const TextStyle(color: CouleursPad.texteDoux, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}