import 'package:flutter/material.dart';
import 'package:pad_training_mobile/theme/theme_pad.dart';

/// Une tuile du tableau de bord (Présences, Évaluations, Justifications, Rapport).
class TuileTableau extends StatelessWidget {
  const TuileTableau({
    required this.icone,
    required this.couleur,
    required this.titre,
    required this.sousTitre,
    required this.onTap,
    this.enAttente = false,
    this.etiquette,
    super.key,
  });

  final IconData icone;
  final Color couleur;
  final String titre;
  final String sousTitre;
  final VoidCallback onTap;

  /// Affiche un point orange quand quelque chose reste à faire.
  final bool enAttente;

  /// Petit texte en haut à droite (par exemple « DIRECT »).
  final String? etiquette;

  @override
  Widget build(BuildContext context) {
    return Material(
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: couleur.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icone, color: couleur, size: 24),
                    ),
                    const Spacer(),
                    if (etiquette != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: CouleursPad.presentFond,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          etiquette!,
                          style: const TextStyle(
                            color: CouleursPad.presentTexte,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    if (enAttente)
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(left: 6),
                        decoration: const BoxDecoration(
                          color: CouleursPad.attente,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  titre,
                  style: const TextStyle(
                    color: CouleursPad.texte,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sousTitre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: CouleursPad.texteDoux, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}