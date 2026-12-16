import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pad_training_mobile/screens/ecran_accueil.dart';
import 'package:pad_training_mobile/services/api_service.dart';
import 'package:pad_training_mobile/services/stockage_sessions.dart';
import 'package:pad_training_mobile/theme/theme_pad.dart';

/// Point de départ de l'application.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // L'application s'utilise en mode portrait, comme une application de terrain.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(PadTrainingApp(api: ApiService(), stockage: StockageSessions()));
}

/// L'application entière : le thème et le premier écran.
class PadTrainingApp extends StatelessWidget {
  const PadTrainingApp({required this.api, required this.stockage, super.key});

  final ApiService api;
  final StockageSessions stockage;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PAD Training',
      debugShowCheckedModeBanner: false,
      theme: ThemePad.clair,
      home: EcranAccueil(api: api, stockage: stockage),
    );
  }
}