import 'package:flutter/material.dart';

/// Un cercle de progression avec la valeur au centre (pour l'en-tête bleu).
class JaugeCirculaire extends StatelessWidget {
  const JaugeCirculaire({
    required this.valeur,
    required this.total,
    required this.titre,
    required this.detail,
    required this.couleur,
    super.key,
  });

  final int valeur;
  final int total;
  final String titre;
  final String detail;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    final progression = total == 0 ? 0.0 : valeur / total;
    final pourcentage = (progression * 100).round();

    return Column(
      children: [
        SizedBox(
          width: 92,
          height: 92,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: progression,
                strokeWidth: 9,
                strokeCap: StrokeCap.round,
                color: couleur,
                backgroundColor: Colors.white.withValues(alpha: 0.18),
              ),
              Center(
                child: Text(
                  '$pourcentage %',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          titre,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
        ),
        Text(
          detail,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
        ),
      ],
    );
  }
}