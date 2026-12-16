import 'package:flutter/material.dart';

/// Les couleurs de l'application PAD Training (une seule source pour tout).
class CouleursPad {
  CouleursPad._();

  static const Color marine = Color(0xFF0B3C7A);
  static const Color bleu = Color(0xFF1E5BC6);
  static const Color ciel = Color(0xFF4F8DF5);
  static const Color fond = Color(0xFFF2F5FA);
  static const Color contour = Color(0xFFE3E9F2);
  static const Color texte = Color(0xFF1B2533);
  static const Color texteDoux = Color(0xFF6B7788);

  static const Color presentFond = Color(0xFFE3F5EA);
  static const Color presentTexte = Color(0xFF1E8A4C);
  static const Color partielFond = Color(0xFFFFF2DD);
  static const Color partielTexte = Color(0xFFB26A00);
  static const Color absentFond = Color(0xFFFDECEC);
  static const Color absentTexte = Color(0xFFC62828);
  static const Color attente = Color(0xFFF5A623);

  /// Le dégradé bleu des en-têtes.
  static const LinearGradient degrade = LinearGradient(
    colors: [marine, bleu],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// L'ombre douce des cartes.
  static const List<BoxShadow> ombre = [
    BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6)),
  ];
}

/// Le thème de l'application : tous les écrans le suivent automatiquement.
class ThemePad {
  ThemePad._();

  static final BorderRadius _arrondi = BorderRadius.circular(14);

  static ThemeData get clair {
    final couleurs = ColorScheme.fromSeed(
      seedColor: CouleursPad.bleu,
      primary: CouleursPad.bleu,
      secondary: CouleursPad.marine,
      surface: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: couleurs,
      scaffoldBackgroundColor: CouleursPad.fond,
      appBarTheme: const AppBarTheme(
        backgroundColor: CouleursPad.marine,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: CouleursPad.contour),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CouleursPad.bleu,
          minimumSize: const Size(64, 54),
          shape: RoundedRectangleBorder(borderRadius: _arrondi),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 54),
          foregroundColor: CouleursPad.bleu,
          side: const BorderSide(color: CouleursPad.contour),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: _arrondi),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(color: CouleursPad.texteDoux),
        border: OutlineInputBorder(
          borderRadius: _arrondi,
          borderSide: const BorderSide(color: CouleursPad.contour),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: _arrondi,
          borderSide: const BorderSide(color: CouleursPad.contour),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: _arrondi,
          borderSide: const BorderSide(color: CouleursPad.bleu, width: 2),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: CouleursPad.bleu,
        side: const BorderSide(color: CouleursPad.contour),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: CouleursPad.texte,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerTheme: const DividerThemeData(color: CouleursPad.contour),
    );
  }
}