import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pad_training_mobile/services/api_service.dart';
import 'package:pad_training_mobile/services/stockage_sessions.dart';
import 'package:pad_training_mobile/theme/theme_pad.dart';

/// Ajouter une session sur ce téléphone avec la clé reçue par e-mail.
class EcranAjoutSession extends StatefulWidget {
  const EcranAjoutSession({required this.api, required this.stockage, super.key});

  final ApiService api;
  final StockageSessions stockage;

  @override
  State<EcranAjoutSession> createState() => _EcranAjoutSessionState();
}

class _EcranAjoutSessionState extends State<EcranAjoutSession> {
  final _formulaire = GlobalKey<FormState>();
  final _champCle = TextEditingController();
  bool _envoi = false;

  // Une clé ressemble à : 4821-7365
  static final RegExp _formatCle = RegExp(r'^\d{4}-\d{4}$');

  @override
  void dispose() {
    _champCle.dispose();
    super.dispose();
  }

  String? _verifierCle(String? valeur) {
    final cle = (valeur ?? '').trim();
    if (cle.isEmpty) {
      return 'Saisissez la clé reçue par e-mail.';
    }
    if (!_formatCle.hasMatch(cle)) {
      return 'La clé contient 8 chiffres, par exemple 4821-7365.';
    }
    return null;
  }

  Future<void> _ouvrir() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() => _envoi = true);
    try {
      final session = await widget.api.ouvrirSession(_champCle.text.trim());
      await widget.stockage.enregistrer(session);
      if (!mounted) return;
      Navigator.of(context).pop(session);
    } on ApiException catch (erreur) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erreur.message)));
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter une session')),
      body: SafeArea(
        child: Form(
          key: _formulaire,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F0FE),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.mail_outline, color: CouleursPad.bleu),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Saisissez la clé d\'accès reçue par e-mail lorsque vous avez été '
                        'désigné superviseur de la session.',
                        style: TextStyle(color: CouleursPad.texte, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _champCle,
                validator: _verifierCle,
                keyboardType: TextInputType.number,
                inputFormatters: [FormatCle()],
                autocorrect: false,
                enableSuggestions: false,
                style: const TextStyle(fontSize: 22, letterSpacing: 4, fontWeight: FontWeight.w700),
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _ouvrir(),
                decoration: const InputDecoration(
                  labelText: 'Clé de session',
                  hintText: '0000-0000',
                  prefixIcon: Icon(Icons.key_outlined),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _envoi ? null : _ouvrir,
                child: _envoi
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text('Ouvrir la session'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Garde seulement les chiffres (8 au maximum) et ajoute le tiret au milieu : 48217365 devient 4821-7365.
class FormatCle extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue ancien, TextEditingValue nouveau) {
    var chiffres = nouveau.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (chiffres.length > 8) {
      chiffres = chiffres.substring(0, 8);
    }
    final texte = chiffres.length > 4 ? '${chiffres.substring(0, 4)}-${chiffres.substring(4)}' : chiffres;
    return TextEditingValue(
      text: texte,
      selection: TextSelection.collapsed(offset: texte.length),
    );
  }
}