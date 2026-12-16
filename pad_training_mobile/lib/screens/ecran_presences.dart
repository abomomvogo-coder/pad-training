import 'package:flutter/material.dart';
import 'package:pad_training_mobile/models/participant_statut.dart';
import 'package:pad_training_mobile/models/session_formation.dart';
import 'package:pad_training_mobile/models/statut_presence.dart';
import 'package:pad_training_mobile/services/api_service.dart';
import 'package:pad_training_mobile/theme/theme_pad.dart';
import 'package:pad_training_mobile/widgets/badge_statut.dart';

/// Les filtres en haut de la liste.
enum FiltrePresence { tous, aRenseigner, presents, partiels, absents }

/// Le superviseur marque chaque participant Présent, Partiel ou Absent.
class EcranPresences extends StatefulWidget {
  const EcranPresences({required this.api, required this.session, super.key});

  final ApiService api;
  final SessionFormation session;

  @override
  State<EcranPresences> createState() => _EcranPresencesState();
}

class _EcranPresencesState extends State<EcranPresences> {
  List<ParticipantStatut> _participants = [];

  /// Les choix pas encore enregistrés (numéro de présence → statut).
  final Map<int, StatutPresence> _modifications = {};
  FiltrePresence _filtre = FiltrePresence.tous;
  bool _chargement = true;
  bool _enregistrement = false;
  String? _erreur;

  bool get _lectureSeule => widget.session.estTerminee;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    try {
      final participants = await widget.api.chargerPresences(widget.session.cle);
      if (!mounted) return;
      setState(() {
        _participants = participants;
        _chargement = false;
        _erreur = null;
      });
    } on ApiException catch (erreur) {
      if (!mounted) return;
      setState(() {
        _chargement = false;
        _erreur = erreur.message;
      });
    }
  }

  /// Le statut affiché : le choix en cours s'il existe, sinon celui du serveur.
  StatutPresence? _statut(ParticipantStatut participant) {
    return _modifications[participant.presenceId] ?? participant.statut;
  }

  void _choisir(ParticipantStatut participant, StatutPresence statut) {
    setState(() {
      if (participant.statut == statut) {
        _modifications.remove(participant.presenceId);
      } else {
        _modifications[participant.presenceId] = statut;
      }
    });
  }

  void _marquerPresentsLesNonRenseignes() {
    setState(() {
      for (final participant in _participants) {
        if (_statut(participant) == null) {
          _modifications[participant.presenceId] = StatutPresence.present;
        }
      }
    });
  }

  Future<void> _enregistrer() async {
    setState(() => _enregistrement = true);
    try {
      final participants = await widget.api.enregistrerPresences(
        widget.session.cle,
        Map.of(_modifications),
      );
      if (!mounted) return;
      setState(() {
        _participants = participants;
        _modifications.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Présences enregistrées.')),
      );
    } on ApiException catch (erreur) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erreur.message)));
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  int _compter(FiltrePresence filtre) => _participants.where((p) => _correspond(p, filtre)).length;

  bool _correspond(ParticipantStatut participant, FiltrePresence filtre) {
    final statut = _statut(participant);
    return switch (filtre) {
      FiltrePresence.tous => true,
      FiltrePresence.aRenseigner => statut == null,
      FiltrePresence.presents => statut == StatutPresence.present,
      FiltrePresence.partiels => statut == StatutPresence.partiel,
      FiltrePresence.absents => statut == StatutPresence.absent,
    };
  }

  Future<bool> _confirmerSortie() async {
    final quitter = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifications non enregistrées'),
        content: const Text('Voulez-vous quitter sans enregistrer vos choix ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Rester')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Quitter')),
        ],
      ),
    );
    return quitter == true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _modifications.isEmpty,
      onPopInvokedWithResult: (dejaFerme, _) async {
        if (dejaFerme) return;
        final navigateur = Navigator.of(context);
        if (await _confirmerSortie()) {
          navigateur.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Présences')),
        body: _contenu(),
        bottomNavigationBar: _lectureSeule || _chargement || _erreur != null
            ? null
            : SafeArea(
                minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: FilledButton(
                  onPressed: _modifications.isEmpty || _enregistrement ? null : _enregistrer,
                  child: _enregistrement
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : Text(
                          _modifications.isEmpty
                              ? 'Aucune modification'
                              : 'Enregistrer (${_modifications.length} modification${_modifications.length > 1 ? 's' : ''})',
                        ),
                ),
              ),
      ),
    );
  }

  Widget _contenu() {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erreur != null) {
      return Center(
        child: Padding(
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
      );
    }

    final visibles = _participants.where((p) => _correspond(p, _filtre)).toList();
    final libelles = {
      FiltrePresence.tous: 'Tous',
      FiltrePresence.aRenseigner: 'À renseigner',
      FiltrePresence.presents: 'Présents',
      FiltrePresence.partiels: 'Partiels',
      FiltrePresence.absents: 'Absents',
    };

    return Column(
      children: [
        if (_lectureSeule)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: CouleursPad.fond,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: CouleursPad.contour),
            ),
            child: const Text(
              'Session clôturée : les présences ne peuvent plus être modifiées.',
              style: TextStyle(color: CouleursPad.texteDoux),
            ),
          ),
        SizedBox(
          height: 60,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            children: [
              for (final filtre in FiltrePresence.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('${libelles[filtre]} (${_compter(filtre)})'),
                    selected: _filtre == filtre,
                    showCheckmark: false,
                    labelStyle: TextStyle(
                      color: _filtre == filtre ? Colors.white : CouleursPad.texte,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _filtre = filtre),
                  ),
                ),
            ],
          ),
        ),
        if (!_lectureSeule && _compter(FiltrePresence.aRenseigner) > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _marquerPresentsLesNonRenseignes,
                icon: const Icon(Icons.done_all),
                label: const Text('Marquer présents les non renseignés'),
              ),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _charger,
            child: visibles.isEmpty
                ? ListView(
                    children: const [
                      Padding(
                        padding: EdgeInsets.all(40),
                        child: Text(
                          'Aucun participant dans cette catégorie.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: CouleursPad.texteDoux),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    itemCount: visibles.length,
                    itemBuilder: (context, index) => _carte(visibles[index]),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _carte(ParticipantStatut participant) {
    final statut = _statut(participant);
    final modifie = _modifications.containsKey(participant.presenceId);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: CouleursPad.ombre,
        border: Border.all(color: modifie ? CouleursPad.ciel : Colors.transparent, width: 1.5),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFE8F0FE),
                foregroundColor: CouleursPad.bleu,
                child: Text(participant.initiales, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      participant.nomComplet,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    Text(
                      participant.details,
                      style: const TextStyle(color: CouleursPad.texteDoux, fontSize: 13),
                    ),
                    // BF-05 : heure d'arrivée (et de départ) d'un participant partiel.
                    if (statut == StatutPresence.partiel && participant.horaires != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          children: [
                            const Icon(Icons.schedule, size: 14, color: CouleursPad.partielTexte),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                participant.horaires!,
                                style: const TextStyle(
                                  color: CouleursPad.partielTexte,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              BadgeStatut(statut: statut),
            ],
          ),
          if (!_lectureSeule) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                for (final choix in StatutPresence.values)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: choix == StatutPresence.absent ? 0 : 8),
                      child: _boutonStatut(participant, choix, statut == choix),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _boutonStatut(ParticipantStatut participant, StatutPresence choix, bool choisi) {
    final (fond, texte) = switch (choix) {
      StatutPresence.present => (CouleursPad.presentFond, CouleursPad.presentTexte),
      StatutPresence.partiel => (CouleursPad.partielFond, CouleursPad.partielTexte),
      StatutPresence.absent => (CouleursPad.absentFond, CouleursPad.absentTexte),
    };

    return Material(
      color: choisi ? fond : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _choisir(participant, choix),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: choisi ? texte : CouleursPad.contour, width: choisi ? 1.5 : 1),
          ),
          child: Text(
            choix.libelle,
            style: TextStyle(
              color: choisi ? texte : CouleursPad.texteDoux,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}