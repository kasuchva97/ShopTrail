import 'package:flutter/material.dart';

const trailGreen = Color(0xFF174B3C);
const trailBackground = Color(0xFFF7F7F2);

final shopTrailTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: trailGreen),
  scaffoldBackgroundColor: trailBackground,
  appBarTheme: const AppBarTheme(
    backgroundColor: trailBackground,
    surfaceTintColor: Colors.transparent,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: trailGreen,
      minimumSize: const Size(48, 54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
);
