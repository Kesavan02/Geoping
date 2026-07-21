import 'package:flutter/material.dart';

class AppThemes {
  static final ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF0A0F1D), // Premium deep night dark blue
    cardColor: const Color(0xFF161F38), // Midnight blue for containers/cards
    dividerColor: Colors.white.withValues(alpha: 0.1),
    dialogTheme: const DialogThemeData(
      backgroundColor: Color(0xFF161F38),
    ),
    primaryColor: Colors.amberAccent,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.amberAccent,
      brightness: Brightness.dark,
      surface: const Color(0xFF101726),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0A0F1D),
      foregroundColor: Colors.white,
      elevation: 0,
      iconTheme: IconThemeData(color: Colors.white),
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: Colors.white),
      bodyMedium: TextStyle(color: Colors.white70),
      titleLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
    ),
  );

  static final ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: const Color(0xFFF1F5F9), // Cool light grey/blue
    cardColor: Colors.white,
    dividerColor: Colors.black.withValues(alpha: 0.1),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
    ),
    primaryColor: Colors.amber[800],
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.amber,
      brightness: Brightness.light,
      surface: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      elevation: 1,
      iconTheme: IconThemeData(color: Colors.black),
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: Colors.black87),
      bodyMedium: TextStyle(color: Colors.black54),
      titleLarge: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
    ),
  );
}
