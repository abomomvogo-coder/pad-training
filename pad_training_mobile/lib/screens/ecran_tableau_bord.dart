import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pad_training_mobile/models/session_formation.dart';
import 'package:pad_training_mobile/models/tableau_bord.dart';
import 'package:pad_training_mobile/screens/ecran_evaluations.dart';
import 'package:pad_training_mobile/screens/ecran_justifications.dart';
import 'package:pad_training_mobile/screens/ecran_presences.dart';
import 'package:pad_training_mobile/screens/ecran_rapport.dart';
import 'package:pad_training_mobile/services/api_service.dart';
import 'package:pad_training_mobile/services/stockage_sessions.dart';
import 'package:pad_training_mobile/theme/theme_pad.dart';
import 'package:pad_training_mobile/widgets/compteur.dart';
import 'package:pad_training_mobile/widgets/jauge_circulaire.dart';
import 'package:pad_training_mobile/widgets/tuile_tableau.dart';
import 'package:url_launcher/url_launcher.dart';

/// Le tableau de bord d'une session : tout le travail du superviseur part d'ici.
class EcranTableauBord extends StatefulWidget {
  const EcranTableauBord({
    required this.api,
    required this.stockage,
    required this.session,
    super.key,
  });

  final ApiService api;
  final StockageSessions stockage;
  final SessionFormation session;

  @override
  State<EcranTableauBord> createState() => _EcranTableauBordState();
}

class _EcranTableauBordState extends State<EcranTableauBord> {
  TableauBord? _tableau;
  String? _erreur;
  bool _action = false;
  Timer? _minuteur;

  String get _cle => widget.session.cle;

  @override
  void initState() {
    super.initState();
    _charger();
    // Les réponses des participants arrivent en direct : on actualise toutes les 15 secondes.
    _minuteur = Timer.periodic(const Duration(seconds: 15), (_) => _charger());
  }

  @override
  void dispose() {
    _minuteur?.cancel();
    super.dispose();
  }

  Future<void> _charger() async {
    try {
      final tableau = await widget.api.chargerTableauBord(_cle);
      await widget.stockage.enregistrer(tableau.session);
      if (!mounted) return;
      setState(() {
        _tableau = tableau;
        _erreur = null;
      });
    } on ApiException catch (erreur) {
      if (!mounted) return;
      setState(() => _erreur = erreur.message);
    }
  }

  void _message(String texte) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  Future<void> _ouvrir(Widget ecran) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ecran));
    await _charger();
  }

  Future<void> _cloturer(TableauBord tableau) async {
    if (!tableau.bilan.toutRenseigne) {
      _message('Renseignez d\'abord toutes les présences (${tableau.bilan.aRenseigner} restante(s)).');
      return;
    }
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clôturer la session ?'),
        content: Text(
          'Bilan : ${tableau.bilan.resume}.\n\n'
          'Après la clôture, les présences ne pourront plus être modifiées.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Clôturer')),
        ],
      ),
    );
    if (confirme != true) return;

    setState(() => _action = true);
    try {
      await widget.api.cloturerSession(_cle);
      _message('Session clôturée.');
      await _charger();
    } on ApiException catch (erreur) {
      _message(erreur.message);
    } finally {
      if (mounted) setState(() => _action = false);
    }
  }

  /// Montre au superviseur le message qui va partir, puis l'envoie s'il confirme.
  Future<void> _envoyer({
    required String titre,
    required String destinataires,
    required String apercu,
    required Future<int> Function() envoi,
  }) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titre),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(destinataires),
              const SizedBox(height: 16),
              const Text(
                'Aperçu du message',
                style: TextStyle(fontWeight: FontWeight.w700, color: CouleursPad.texteDoux),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CouleursPad.fond,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(apercu, style: const TextStyle(height: 1.4)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Envoyer')),
        ],
      ),
    );
    if (confirme != true) return;

    setState(() => _action = true);
    try {
      final nombre = await envoi();
      _message(nombre == 0 ? 'Aucun mail à envoyer.' : '$nombre mail(s) envoyé(s).');
      await _charger();
    } on ApiException catch (erreur) {
      _message(erreur.message);
    } finally {
      if (mounted) setState(() => _action = false);
    }
  }

  Future<void> _telechargerRapport() async {
    final ouvert = await launchUrl(
      widget.api.lienRapportPdf(_cle),
      mode: LaunchMode.externalApplication,
    );
    if (!ouvert) {
      _message('Impossible d\'ouvrir le rapport PDF.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tableau = _tableau;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de bord'),
        actions: [
          IconButton(
            tooltip: 'Télécharger le rapport (PDF)',
            onPressed: tableau == null ? null : _telechargerRapport,
            icon: const Icon(Icons.download_outlined),
          ),
        ],
      ),
      body: tableau == null
          ? Center(
              child: _erreur == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.wifi_off, size: 48, color: CouleursPad.texteDoux),
                          const SizedBox(height: 12),
                          Text(_erreur!, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          OutlinedButton(onPressed: _charger, child: const Text('Réessayer')),
                        ],
                      ),
                    ),
            )
          : RefreshIndicator(
              onRefresh: _charger,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  if (_erreur != null) _bandeauHorsLigne(),
                  _enTete(tableau),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Compteur(valeur: tableau.bilan.inscrits, libelle: 'Inscrits', couleur: CouleursPad.bleu),
                      Compteur(
                        valeur: tableau.bilan.presents,
                        libelle: 'Présents',
                        couleur: CouleursPad.presentTexte,
                      ),
                      Compteur(
                        valeur: tableau.bilan.partiels,
                        libelle: 'Partiels',
                        couleur: CouleursPad.partielTexte,
                      ),
                      Compteur(valeur: tableau.bilan.absents, libelle: 'Absents', couleur: CouleursPad.absentTexte),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _tuiles(tableau),
                  const SizedBox(height: 24),
                  if (tableau.session.estTerminee) _envois(tableau) else _cloture(tableau),
                ],
              ),
            ),
    );
  }

  Widget _bandeauHorsLigne() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CouleursPad.partielFond,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(Icons.wifi_off, color: CouleursPad.partielTexte, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Hors ligne : les données affichées sont celles du dernier chargement.',
              style: TextStyle(color: CouleursPad.partielTexte, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _enTete(TableauBord tableau) {
    final session = tableau.session;
    final blanc = Colors.white.withValues(alpha: 0.9);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: CouleursPad.degrade,
        borderRadius: BorderRadius.circular(22),
        boxShadow: CouleursPad.ombre,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              session.estTerminee ? 'Session terminée' : 'Session en cours',
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            session.titre,
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          _ligneInfo(Icons.calendar_today_outlined, '${session.periode}  ·  ${session.horaires}', blanc),
          if (session.lieu.isNotEmpty) _ligneInfo(Icons.place_outlined, session.lieu, blanc),
          if (session.superviseur != null) _ligneInfo(Icons.person_outline, session.superviseur!, blanc),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // RG-04 : le bilan compte les présents sur les inscrits (« 5 / 6 »).
              JaugeCirculaire(
                valeur: tableau.bilan.presents,
                total: tableau.bilan.inscrits,
                titre: 'Présence',
                detail: '${tableau.bilan.presents}/${tableau.bilan.inscrits} présents',
                couleur: const Color(0xFF6EE7A8),
              ),
              JaugeCirculaire(
                valeur: tableau.evaluationsRecues,
                total: tableau.evaluables,
                titre: 'Évaluations',
                detail: '${tableau.evaluationsRecues}/${tableau.evaluables} participants',
                couleur: const Color(0xFFFFD166),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ligneInfo(IconData icone, String texte, Color couleur) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icone, size: 16, color: couleur),
          const SizedBox(width: 8),
          Expanded(child: Text(texte, style: TextStyle(color: couleur, fontSize: 13))),
        ],
      ),
    );
  }

  Widget _tuiles(TableauBord tableau) {
    final bilan = tableau.bilan;
    final tuiles = [
      TuileTableau(
        icone: Icons.groups_outlined,
        couleur: CouleursPad.bleu,
        titre: 'Présences',
        sousTitre: bilan.toutRenseigne ? 'Toutes renseignées' : '${bilan.aRenseigner} à renseigner',
        enAttente: !bilan.toutRenseigne,
        onTap: () => _ouvrir(EcranPresences(api: widget.api, session: tableau.session)),
      ),
      TuileTableau(
        icone: Icons.forum_outlined,
        couleur: const Color(0xFF7C4DFF),
        titre: 'Évaluations',
        sousTitre: '${tableau.evaluationsRecues} réponse(s)',
        etiquette: tableau.session.estTerminee ? 'DIRECT' : null,
        onTap: () => _ouvrir(EcranEvaluations(api: widget.api, cle: _cle)),
      ),
      TuileTableau(
        icone: Icons.assignment_late_outlined,
        couleur: CouleursPad.partielTexte,
        titre: 'Justifications',
        sousTitre: '${tableau.justificationsRecues}/${tableau.aJustifier} reçue(s)',
        onTap: () => _ouvrir(EcranJustifications(api: widget.api, cle: _cle)),
      ),
      TuileTableau(
        icone: Icons.edit_note_outlined,
        couleur: CouleursPad.presentTexte,
        titre: 'Rapport',
        sousTitre: tableau.rapport.libelle,
        enAttente: tableau.rapport != EtatRapport.finalise,
        onTap: () => _ouvrir(EcranRapport(api: widget.api, session: tableau.session)),
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.2,
      children: tuiles,
    );
  }

  Widget _titreSection(String texte) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        texte.toUpperCase(),
        style: const TextStyle(
          color: CouleursPad.texteDoux,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _cloture(TableauBord tableau) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titreSection('Fin de session'),
        FilledButton.icon(
          onPressed: _action ? null : () => _cloturer(tableau),
          icon: const Icon(Icons.flag_outlined),
          label: const Text('Clôturer la session'),
        ),
        const SizedBox(height: 8),
        const Text(
          'Les envois aux participants seront disponibles après la clôture.',
          textAlign: TextAlign.center,
          style: TextStyle(color: CouleursPad.texteDoux, fontSize: 12),
        ),
      ],
    );
  }

  Widget _envois(TableauBord tableau) {
    final session = tableau.session;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titreSection('Envois aux participants'),
        FilledButton.icon(
          onPressed: _action || tableau.evaluationsEnAttente == 0
              ? null
              : () => _envoyer(
                    titre: 'Fiche d\'évaluation',
                    destinataires: 'Envoi à ${tableau.evaluationsEnAttente} participant(s) présent(s) '
                        'ou partiel(s) qui n\'ont pas encore répondu.',
                    apercu: 'Bonjour [prénom],\n\n'
                        'Merci d\'avoir participé à la session « ${session.titre} » '
                        'du ${session.periode}.\n'
                        'Donnez votre avis sur la formation en remplissant la fiche d\'évaluation : '
                        '[lien personnel]\n\n'
                        'La fiche rappelle au participant son statut et lui demande son commentaire.',
                    envoi: () => widget.api.envoyerFichesEvaluation(_cle),
                  ),
          icon: const Icon(Icons.send_outlined),
          label: Text('Évaluation aux non-répondants (${tableau.evaluationsEnAttente})'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _action || tableau.justificationsEnAttente == 0
              ? null
              : () => _envoyer(
                    titre: 'Demande de justification',
                    destinataires: 'Envoi à ${tableau.justificationsEnAttente} participant(s) partiel(s) '
                        'ou absent(s) qui n\'ont pas encore justifié.',
                    apercu: 'Bonjour [prénom],\n\n'
                        'Vous avez été absent(e) ou partiellement présent(e) à la session '
                        '« ${session.titre} » du ${session.periode}.\n'
                        'Merci de justifier votre absence en cliquant sur ce lien : [lien personnel]',
                    envoi: () => widget.api.demanderJustifications(_cle),
                  ),
          icon: const Icon(Icons.mark_email_unread_outlined),
          label: Text('Demander les justifications (${tableau.justificationsEnAttente})'),
        ),
        const SizedBox(height: 24),
        _titreSection('Rapport'),
        OutlinedButton.icon(
          onPressed: _telechargerRapport,
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const Text('Télécharger le rapport (PDF)'),
        ),
      ],
    );
  }
}