import 'package:flutter/material.dart';

class AppTheme {
  static const mint = Color(0xFFB4CCC0);
  static const cream = Color(0xFFFBFAF6);
  static const green = Color(0xFF97B78D);
  static const lavender = Color(0xFFDCD8ED);
  static const peach = Color(0xFFF2D9CA);
  static const black = Color(0xFF151713);

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: cream,
      colorScheme: ColorScheme.fromSeed(seedColor: green, surface: cream),
    );
  }

  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
        brightness: Brightness.dark,
      ),
    );
  }
}
