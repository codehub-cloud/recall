import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class P {
  static const cream = Color(0xFFF8F4EE);
  static const coral = Color(0xFFFF7A50);
  static const navy = Color(0xFF0F1F2D);
  static const lavender = Color(0xFFE9E6FF);
  static const sand = Color(0xFFF2ECE3);
  static const card = Color(0xFFFFFDFA);
  static Color get outline => navy.withValues(alpha: 0.12);
  static Color get soft => navy.withValues(alpha: 0.65);
}

TextStyle serif(double size, {Color color = P.navy, bool italic = false}) =>
    GoogleFonts.instrumentSerif(
      fontSize: size,
      color: color,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      height: 1.05,
    );

TextStyle label(double size, {Color color = P.navy}) => GoogleFonts.syne(
      fontSize: size,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.4,
      color: color,
    );

TextStyle body(double size,
        {Color color = P.navy, FontWeight w = FontWeight.w400}) =>
    GoogleFonts.publicSans(
        fontSize: size, color: color, fontWeight: w, height: 1.4);

ThemeData buildTheme() {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: P.navy.withValues(alpha: 0.25)),
  );
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: P.cream,
    colorScheme: const ColorScheme.light(
      primary: P.coral,
      onPrimary: P.navy,
      secondary: P.navy,
      surface: P.card,
      onSurface: P.navy,
    ),
    textTheme: GoogleFonts.publicSansTextTheme(),
    dialogTheme: DialogThemeData(
      backgroundColor: P.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: P.card,
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: P.coral, width: 2),
      ),
      labelStyle: body(14, color: P.soft),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: P.coral,
      inactiveTrackColor: P.lavender,
      thumbColor: P.coral,
      overlayColor: Color(0x33FF7A50),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: P.navy,
      behavior: SnackBarBehavior.floating,
      contentTextStyle: body(14, color: P.cream),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerColor: P.outline,
  );
}
