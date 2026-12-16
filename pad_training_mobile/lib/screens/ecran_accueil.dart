import 'package:flutter/material.dart';
import 'package:pad_training_mobile/models/session_formation.dart';
import 'package:pad_training_mobile/outils/formats.dart';
import 'package:pad_training_mobile/screens/ecran_ajout_session.dart';
import 'package:pad_training_mobile/screens/ecran_tableau_bord.dart';
import 'package:pad_training_mobile/services/api_service.dart';
import 'package:pad_training_mobile/services/stockage_sessions.dart';
import 'package:pad_training_mobile/theme/theme_pad.dart';
import 'package:pad_training_mobile/widgets/carte_session.dart';

/// L'accueil : les sessions que le superviseur a ajoutées sur ce téléphone.
class EcranAccueil extends StatefulWidget {
  const EcranAccueil({required this.api, required this.stockage, super.key});

  final ApiService api;
  final StockageSessions stockage;

  @override
  State<EcranAccueil> createState() => _EcranAccueilState();
}

class _EcranAccueilState extends State<EcranAccueil> {
  List<SessionFormation> _sessions = [];
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  /// Lit les sessions du téléphone, puis les met à jour depuis le serveur.
  Future<void> _charger() async {
    final locales = await widget.stockage.lister();
    if (!mounted) return;
    setState(() {
      _sessions = locales;
      _chargement = false;
    });

    // Toutes les sessions sont interrogées en même temps : hors ligne, on n'attend
    // plus 15 secondes par session.
    final resultats = await Future.wait(
      locales.map((session) async {
        try {
          return await widget.api.ouvrirSession(session.cle);
        } on ApiException {
          return null; // Hors ligne : on garde la version enregistrée sur le téléphone.
        }
      }),
    );
    // Enregistrées une par une : deux écritures en même temps s'écraseraient.
    for (final aJour in resultats) {
      if (aJour != null) {
        await widget.stockage.enregistrer(aJour);
      }
    }
    final misesAJour = await widget.stockage.lister();
    if (!mounted) return;
    setState(() => _sessions = misesAJour);
  }

  Future<void> _ajouterSession() async {
    final ajoutee = await Navigator.of(context).push<SessionFormation>(
      MaterialPageRoute(
        builder: (_) => EcranAjoutSession(api: widget.api, stockage: widget.stockage),
      ),
    );
    if (ajoutee != null) {
      await _charger();
      if (!mounted) return;
      _ouvrir(ajoutee);
    }
  }

  Future<void> _ouvrir(SessionFormation session) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EcranTableauBord(
          api: widget.api,
          stockage: widget.stockage,
          session: session,
        ),
      ),
    );
    await _charger();
  }

  Future<void> _retirer(SessionFormation session) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Retirer la session ?'),
        content: Text(
          '« ${session.titre} » sera retirée de ce téléphone. '
          'Vous pourrez l\'ajouter à nouveau avec sa clé.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Retirer')),
        ],
      ),
    );
    if (confirme == true) {
      await widget.stockage.retirer(session.cle);
      await _charger();
    }
  }

  @override
  Widget build(BuildContext context) {
    final nombre = _sessions.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Mes sessions')),
      body: RefreshIndicator(
        onRefresh: _charger,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: CouleursPad.degrade,
                borderRadius: BorderRadius.circular(22),
                boxShadow: CouleursPad.ombre,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Formats.dateLongue(DateTime.now()),
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Bonjour Monsieur le Superviseur',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    nombre == 0
                        ? 'Ajoutez votre première session avec la clé reçue par e-mail.'
                        : '$nombre session${nombre > 1 ? 's' : ''} à superviser sur cet appareil.',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'MES SESSIONS',
              style: TextStyle(
                color: CouleursPad.texteDoux,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            if (_chargement)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_sessions.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: CouleursPad.ombre,
                ),
                child: const Column(
                  children: [
                    Icon(Icons.event_note_outlined, size: 48, color: CouleursPad.ciel),
                    SizedBox(height: 12),
                    Text(
                      'Aucune session pour le moment',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Appuyez sur « Ajouter une session » en bas de l\'écran.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: CouleursPad.texteDoux),
                    ),
                  ],
                ),
              )
            else
              for (final session in _sessions)
                GestureDetector(
                  onLongPress: () => _retirer(session),
                  child: CarteSession(session: session, onTap: () => _ouvrir(session)),
                ),
            if (_sessions.isNotEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Appui long sur une session pour la retirer de ce téléphone.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: CouleursPad.texteDoux, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: FilledButton.icon(
          onPressed: _ajouterSession,
          icon: const Icon(Icons.add),
          label: const Text('Ajouter une session'),
        ),
      ),
    );
  }
}