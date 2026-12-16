import 'package:flutter/material.dart';
import 'package:pad_training_mobile/models/rapport.dart';
import 'package:pad_training_mobile/models/session_formation.dart';
import 'package:pad_training_mobile/models/tableau_bord.dart';
import 'package:pad_training_mobile/outils/formats.dart';
import 'package:pad_training_mobile/services/api_service.dart';
import 'package:pad_training_mobile/theme/theme_pad.dart';
import 'package:url_launcher/url_launcher.dart';

/// Le superviseur rédige le rapport de la session.
class EcranRapport extends StatefulWidget {
  const EcranRapport({required this.api, required this.session, super.key});

  final ApiService api;
  final SessionFormation session;

  @override
  State<EcranRapport> createState() => _EcranRapportState();
}

class _EcranRapportState extends State<EcranRapport> {
  final _deroulement = TextEditingController();
  final _pointsForts = TextEditingController();
  final _difficultes = TextEditingController();
  final _recommandations = TextEditingController();

  Rapport? _rapport;
  String? _erreur;
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _deroulement.dispose();
    _pointsForts.dispose();
    _difficultes.dispose();
    _recommandations.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    try {
      final rapport = await widget.api.chargerRapport(widget.session.cle);
      if (!mounted) return;
      setState(() {
        _rapport = rapport;
        _erreur = null;
        _deroulement.text = rapport.deroulement;
        _pointsForts.text = rapport.pointsForts;
        _difficultes.text = rapport.difficultes;
        _recommandations.text = rapport.recommandations;
      });
    } on ApiException catch (erreur) {
      if (!mounted) return;
      setState(() => _erreur = erreur.message);
    }
  }

  Future<void> _enregistrer({required bool finalise}) async {
    if (finalise && _deroulement.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le déroulement de la session est obligatoire.')),
      );
      return;
    }
    setState(() => _enregistrement = true);
    try {
      final rapport = await widget.api.enregistrerRapport(
        cle: widget.session.cle,
        deroulement: _deroulement.text,
        pointsForts: _pointsForts.text,
        difficultes: _difficultes.text,
        recommandations: _recommandations.text,
        finalise: finalise,
      );
      if (!mounted) return;
      setState(() => _rapport = rapport);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(finalise ? 'Rapport finalisé.' : 'Brouillon enregistré.')),
      );
    } on ApiException catch (erreur) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erreur.message)));
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  Future<void> _telecharger() async {
    final ouvert = await launchUrl(
      widget.api.lienRapportPdf(widget.session.cle),
      mode: LaunchMode.externalApplication,
    );
    if (!ouvert && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d\'ouvrir le rapport PDF.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rapport = _rapport;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapport de session'),
        actions: [
          IconButton(
            tooltip: 'Télécharger le rapport (PDF)',
            onPressed: rapport == null ? null : _telecharger,
            icon: const Icon(Icons.download_outlined),
          ),
        ],
      ),
      body: rapport == null
          ? Center(
              child: _erreur == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_erreur!, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          OutlinedButton(onPressed: _charger, child: const Text('Réessayer')),
                        ],
                      ),
                    ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _etat(rapport),
                const SizedBox(height: 16),
                _champ(
                  controleur: _deroulement,
                  titre: 'Déroulement de la session *',
                  aide: 'Horaires effectifs, contenu abordé, ponctualité, participation...',
                  lignes: 6,
                ),
                _champ(
                  controleur: _pointsForts,
                  titre: 'Points forts',
                  aide: 'Qualité de l\'animation, intérêt des participants...',
                ),
                _champ(
                  controleur: _difficultes,
                  titre: 'Difficultés rencontrées',
                  aide: 'Incidents, retards, matériel, salle...',
                ),
                _champ(
                  controleur: _recommandations,
                  titre: 'Recommandations',
                  aide: 'Ce qu\'il faudrait améliorer pour les prochaines sessions...',
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _enregistrement ? null : () => _enregistrer(finalise: false),
                        child: const Text('Brouillon'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _enregistrement ? null : () => _enregistrer(finalise: true),
                        child: const Text('Finaliser'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _etat(Rapport rapport) {
    final (fond, texte) = switch (rapport.etat) {
      EtatRapport.finalise => (CouleursPad.presentFond, CouleursPad.presentTexte),
      EtatRapport.brouillon => (CouleursPad.partielFond, CouleursPad.partielTexte),
      EtatRapport.nonRedige => (CouleursPad.fond, CouleursPad.texteDoux),
    };
    final maj = rapport.dateMaj;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(Icons.description_outlined, color: texte),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              maj == null
                  ? 'Rapport ${rapport.etat.libelle.toLowerCase()}'
                  : '${rapport.etat.libelle} · modifié le ${Formats.dateHeure(maj)}',
              style: TextStyle(color: texte, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _champ({
    required TextEditingController controleur,
    required String titre,
    required String aide,
    int lignes = 4,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 6),
          TextField(
            controller: controleur,
            minLines: lignes,
            maxLines: null,
            maxLength: 2000,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: aide),
          ),
        ],
      ),
    );
  }
}