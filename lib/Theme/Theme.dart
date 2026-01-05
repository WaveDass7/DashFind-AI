import 'package:flutter/material.dart';

class AppTheme {
  // 🏛️ The "Executive" Palette
  static const Color boneWhite = Color(0xFFF9F9F7); // Warm ivory, looks expensive
  static const Color charcoal = Color(0xFF1A1A1A);  // Softer than pure black
  static const Color mutedGold = Color(0xFFC5A358); // Subtle professional accent
  static const Color silverBorder = Color(0xFFE5E5E5);

  // 🌞 Light Theme (The "Studio" Look)
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: boneWhite,

    colorScheme: ColorScheme.fromSeed(
      seedColor: charcoal,
      primary: charcoal,
      secondary: mutedGold,
      surface: Colors.white,
    ),

    // 1. App Bar: Clean & Centered
    appBarTheme: const AppBarTheme(
      backgroundColor: boneWhite,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: charcoal,
        fontWeight: FontWeight.w300, // Light weight for elegance
        fontSize: 18,
        letterSpacing: 2.0, // Breathing room
      ),
      iconTheme: IconThemeData(color: charcoal, size: 20),
    ),

    // 2. Cards: "Thin-Line" Minimalist
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(0), // Sharp corners = Professional
        side: const BorderSide(color: silverBorder, width: 0.8),
      ),
    ),

    // 3. Buttons: "The Black Label"
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: charcoal,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 32),
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero, // Zero radius is the ultimate pro look
        ),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
          fontSize: 14,
        ),
      ),
    ),

    // 4. Text: High-End Serif/Sans Mix
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        color: charcoal,
        fontWeight: FontWeight.w200, // Ultra-thin
        fontSize: 32,
        letterSpacing: -1.0,
      ),
      bodyLarge: TextStyle(
        color: charcoal,
        fontSize: 16,
        height: 1.5,
      ),
    ),
  );

  // 🌙 Dark Theme (The "Midnight Tuxedo")
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF0F0F0F),

    colorScheme: const ColorScheme.dark(
      primary: Colors.white,
      surface: Color(0xFF1A1A1A),
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0F0F0F),
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w300,
        letterSpacing: 2.0,
      ),
    ),

    cardTheme: CardThemeData(
      color: const Color(0xFF161616),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: Colors.white.withOpacity(0.1), width: 0.8),
      ),
    ),
  );
}