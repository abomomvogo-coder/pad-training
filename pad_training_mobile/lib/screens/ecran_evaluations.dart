import 'package:flutter/material.dart';
import 'package:pad_training_mobile/models/evaluation.dart';
import 'package:pad_training_mobile/services/api_service.dart';
import 'package:pad_training_mobile/theme/theme_pad.dart';

/// Les commentaires des participants sur la formation.
class EcranEvaluations extends StatefulWidget {
  const EcranEvaluations({required this.api, required this.cle, super.key});

  final ApiService api;
  final String cle;

  @override
  State<EcranEvaluations> createState() => _EcranEvaluationsState();
}

class _EcranEvaluationsState extends State<EcranEvaluations> {
  late Future<EvaluationsResume> _resume;

  @override
  void initState() {
    super.initState();
    _resume = widget.api.chargerEvaluations(widget.cle);
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Évaluations')),
      body: FutureBuilder<EvaluationsResume>(
        future: _resume,
        builder: (context, instantane) {
          if (instantane.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (instantane.hasError) {
            return Center(child: Text(instantane.error.toString()));
          }
          final resume = instantane.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.forum_outlined),
                  title: const Text('Commentaires des participants'),
                  subtitle: Text('${resume.nombre} commentaire(s) reçu(s)'),
                ),
              ),
              if (resume.evaluations.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Aucun commentaire reçu pour le moment.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: CouleursPad.texteDoux),
                  ),
                ),
              for (final evaluation in resume.evaluations)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(evaluation.nomComplet, style: textes.titleMedium),
                        const SizedBox(height: 8),
                        Text(evaluation.commentaire),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}