import 'package:flutter/material.dart';

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.secondaryBackground,
    required this.cardBackground,
    required this.primaryText,
    required this.secondaryText,
    required this.accent,
    required this.avatarBg,
  });

  final Color background;
  final Color secondaryBackground;
  final Color cardBackground;
  final Color primaryText;
  final Color secondaryText;
  final Color accent;
  final Color avatarBg;

  // DARK THEME (Mevcut)
  static const AppColors dark = AppColors(
    background: Color(0xFF0F1117),
    secondaryBackground: Color(0xFF252A38),
    cardBackground: Color(0xFF1E2330),
    primaryText: Color(0xFFE8EDF2),
    secondaryText: Color(0xFFE8EDF2),
    accent: Color(0xFF00E5A0),
    avatarBg: Color(0xFF1A1D29),
  );

  // Harmonious Gray and Green Theme
  static const AppColors light = AppColors(
    background: Color(0xFFF5F5F5),
    secondaryBackground: Color(0xFFEEEEEE),
    cardBackground: Color(0xFFFFFFFF),
    primaryText: Color(0xFF212121),
    secondaryText: Color(0xFF757575),
    accent: Color(0xFF4CAF50),
    avatarBg: Color(0xFFDCEDC8),
  );

  @override
  ThemeExtension<AppColors> copyWith({
    Color? background,
    Color? secondaryBackground,
    Color? cardBackground,
    Color? primaryText,
    Color? secondaryText,
    Color? accent,
    Color? avatarBg,
  }) {
    return AppColors(
      background: background ?? this.background,
      secondaryBackground: secondaryBackground ?? this.secondaryBackground,
      cardBackground: cardBackground ?? this.cardBackground,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      accent: accent ?? this.accent,
      avatarBg: avatarBg ?? this.avatarBg,
    );
  }

  @override
  ThemeExtension<AppColors> lerp(
      covariant ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) {
      return this;
    }
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      secondaryBackground:
      Color.lerp(secondaryBackground, other.secondaryBackground, t)!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      avatarBg: Color.lerp(avatarBg, other.avatarBg, t)!,
    );
  }
}

class AppTheme {
  // ✨ MODERN & SICAK AYDINLIK TEMA (Refactor Edildi)
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: AppColors.light.accent,
      scaffoldBackgroundColor: AppColors.light.background,
      // Renkleri AppColors'tan alarak kod tekrarını önlüyoruz
      extensions: const <ThemeExtension<dynamic>>[
        AppColors.light,
      ],

      // Warm & Cozy AppBar
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.light.background,
        // AppColors'tan alındı
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shadowColor: Colors.black.withOpacity(0.03),
        titleTextStyle: TextStyle(
          color: AppColors.light.primaryText, // AppColors'tan alındı
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(
          color: AppColors.light.primaryText, // AppColors'tan alındı
          size: 24,
        ),
      ),

      // Harmonious Gray and Green Input Fields
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.light.cardBackground,
        // AppColors'tan alındı
        labelStyle: TextStyle(
          color: AppColors.light.secondaryText, // AppColors'tan alındı
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: TextStyle(
          color: AppColors.light.secondaryText.withOpacity(0.7),
          fontSize: 15,
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: AppColors.light.secondaryText.withOpacity(0.5),
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: AppColors.light.accent, // AppColors'tan alındı
            width: 2,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: const BorderSide(
            color: Color(0xFFEF4444),
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: const BorderSide(
            color: Color(0xFFEF4444),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
      ),

      // Harmonious Gray and Green Button
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.light.accent,
          // AppColors'tan alındı
          foregroundColor: Colors.white,
          // Yüksek kontrast için beyaz
          elevation: 0,
          shadowColor: AppColors.light.accent.withOpacity(0.3),
          padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 24.0),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ).copyWith(
          elevation: MaterialStateProperty.resolveWith<double>((states) {
            if (states.contains(MaterialState.pressed)) return 0;
            if (states.contains(MaterialState.hovered)) return 2;
            return 0;
          }),
        ),
      ),

// Harmonious Gray and Green Card Theme
      cardTheme: CardTheme(
        color: AppColors.light.cardBackground,
        elevation: 0,
        shadowColor: Colors.black.withOpacity(0.04),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: AppColors.light.secondaryText.withOpacity(0.3),
            width: 1,
          ),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),

      // Harmonious Gray and Green Divider
      dividerTheme: DividerThemeData(
        color: AppColors.light.secondaryText.withOpacity(0.3),
        thickness: 1,
        space: 1,
      ),
    );
  }

  // --- DARK THEME (Değişiklik yok, harika çalışıyor) ---
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: AppColors.dark.accent,
      scaffoldBackgroundColor: AppColors.dark.background,
      extensions: const <ThemeExtension<dynamic>>[
        AppColors.dark,
      ],

      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.dark.background,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: AppColors.dark.primaryText,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(color: AppColors.dark.primaryText),
      ),

      inputDecorationTheme: InputDecorationTheme(
        labelStyle: TextStyle(color: Colors.grey[400]),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.grey.shade700),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: AppColors.dark.accent),
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.dark.accent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}