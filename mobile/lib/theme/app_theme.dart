import 'package:flutter/material.dart';

class AppColors {
  // Édupo atlas palette. Keep legacy names for existing screens.
  static const Color frBlue = Color(0xFF294FF0);
  static const Color frRed = Color(0xFFFF6554);
  static const Color frWhite = Color(0xFFFFFFFF);
  static const Color citron = Color(0xFFDDF16A);

  // Backgrounds
  static const Color background = Color(0xFFF8F6F0);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF171D2D);

  // Text
  static const Color textPrimary = Color(0xFF171D2D);
  static const Color textSecondary = Color(0xFF5D6574);
  static const Color textOnDark = Color(0xFFFFFFFF);
  static const Color textMuted = Color(0xFF626B78);

  // Accents
  static const Color accentBlue = Color(0xFF3B82F6);
  static const Color accentGreen = Color(0xFF10B981);
  static const Color accentOrange = Color(0xFFF59E0B);
  static const Color accentPurple = Color(0xFF8B5CF6);

  // Borders & Dividers
  static const Color border = Color(0xFFE1E0DA);
  static const Color divider = Color(0xFFECEAE4);

  // Glassmorphism
  static const Color glassWhite = Color(0xCCFFFFFF); // 80% white
  static const Color glassBorder = Color(0x33FFFFFF); // 20% white
  static const Color glassShadow = Color(0x0A000000); // very subtle shadow

  // Saturated accents for the law category borders and translucent fills.
  static Color getCategoryColor(String category) =>
      switch (category.trim().toLowerCase()) {
        'législation' => const Color(0xFF5135FF),
        'éducation' => const Color(0xFFA21AFF),
        'santé' => const Color(0xFFFA125E),
        'écologie' => const Color(0xFF16AC41),
        'numérique' => const Color(0xFF00A5D5),
        'logement' => const Color(0xFFFF5810),
        'travail' || 'social' => const Color(0xFFE99100),
        'économie' => const Color(0xFF00A88B),
        'intérieur' => const Color(0xFFDE169E),
        'transports' => const Color(0xFF007FFF),
        'défense' => const Color(0xFF3253BE),
        _ => const Color(0xFF647294),
      };
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Manrope',
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.frBlue,
        primary: AppColors.frBlue,
        secondary: AppColors.frRed,
        surface: AppColors.cardBackground,
        onPrimary: AppColors.textOnDark,
      ),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.frWhite,
        selectedItemColor: AppColors.frBlue,
        unselectedItemColor: AppColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
    );
  }
}
