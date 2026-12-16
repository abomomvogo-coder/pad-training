import 'package:flutter/material.dart';
import 'package:pad_training_mobile/models/justification.dart';
import 'package:pad_training_mobile/services/api_service.dart';
import 'package:pad_training_mobile/theme/theme_pad.dart';
import 'package:pad_training_mobile/widgets/badge_statut.dart';

/// Les justifications envoyées par les participants partiels ou absents.
class EcranJustifications extends StatefulWidget {
  const EcranJustifications({required this.api, required this.cle, super.key});

  final ApiService api;
  final String cle;

  @override
  State<EcranJustifications> createState() => _EcranJustificationsState();
}

class _EcranJustificationsState extends State<EcranJustifications> {
  late Future<List<Justification>> _justifications;

  @override
  void initState() {
    super.initState();
    _justifications = widget.api.chargerJustifications(widget.cle);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Justifications')),
      body: FutureBuilder<List<Justification>>(
        future: _justifications,
        builder: (context, instantane) {
          if (instantane.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (instantane.hasError) {
            return Center(child: Text(instantane.error.toString()));
          }
          final liste = instantane.data!;
          if (liste.isEmpty) {
            return const Center(
              child: Text(
                'Aucune justification reçue pour le moment.',
                style: TextStyle(color: CouleursPad.texteDoux),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: liste.length,
            itemBuilder: (context, index) {
              final justification = liste[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              justification.nomComplet,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          BadgeStatut(statut: justification.statut),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(justification.motif),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}