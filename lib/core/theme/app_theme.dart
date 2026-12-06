import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GtdColors {
  static const Color bg = Color(0xFF030305);
  static const Color surface = Color(0xFF0C0C10);
  static const Color surfaceElevated = Color(0xFF121218);
  static const Color surfaceHighlight = Color(0xFF1A1A23);

  static const Color borderSubtle = Color(0x14FFFFFF); // 8% white
  static const Color borderTopLit = Color(0x26FFFFFF); // 15% white
  static const Color border = Color(0xFF1E1E27);
  static const Color borderStrong = Color(0xFF2E2E3B);

  static const Color textPrimary = Color(0xFFF5F5F7);
  static const Color textSecondary = Color(0xFF8E8E9E);
  static const Color textMuted = Color(0xFF555564);

  // Disciplined single-accent palette: Matte Amber/Gold + Platinum
  static const Color accent = Color(0xFFD4A359);
  static const Color accentSoft = Color(0x22D4A359);

  // Semantic colors (used sparingly)
  static const Color clean = Color(0xFFE5E5EC);
  static const Color danger = Color(0xFFE11D48);
  static const Color dangerSoft = Color(0x1EE11D48);
}

class GtdText {
  static TextStyle display({
    double size = 64,
    FontWeight weight = FontWeight.w700,
    Color color = GtdColors.textPrimary,
    double letterSpacing = -1.5,
    double height = 1.0,
  }) {
    return GoogleFonts.spaceGrotesk(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle mono({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color color = GtdColors.textSecondary,
    double letterSpacing = 1.2,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle label({
    double size = 11,
    Color color = GtdColors.textMuted,
    double letterSpacing = 1.8,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: color,
      letterSpacing: letterSpacing,
    );
  }
}

ThemeData buildGtdTheme() {
  final baseText = GoogleFonts.plusJakartaSansTextTheme(
    ThemeData.dark().textTheme,
  ).apply(
    bodyColor: GtdColors.textPrimary,
    displayColor: GtdColors.textPrimary,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: GtdColors.bg,
    textTheme: baseText,
    colorScheme: const ColorScheme.dark(
      surface: GtdColors.surface,
      primary: GtdColors.textPrimary,
      onPrimary: GtdColors.bg,
      secondary: GtdColors.accent,
      error: GtdColors.danger,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: GtdColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.spaceGrotesk(
        color: GtdColors.textPrimary,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.0,
      ),
    ),
    dividerColor: GtdColors.borderSubtle,
    snackBarTheme: SnackBarThemeData(
      backgroundColor: GtdColors.surfaceElevated,
      contentTextStyle: GoogleFonts.plusJakartaSans(
        color: GtdColors.textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: GtdColors.borderStrong),
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

InputDecoration gtdInputDecoration(String hint, {Color? focusColor}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: GtdColors.textMuted, fontSize: 13),
    filled: true,
    fillColor: GtdColors.bg,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: GtdColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: GtdColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: focusColor ?? GtdColors.accent),
    ),
  );
}

/// Top-lit obsidian surface with subtle upper light catch instead of heavy boxes.
class GtdCard extends StatelessWidget {
  const GtdCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderColor,
    this.radius = 20,
    this.highlight = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final double radius;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: highlight
              ? const [Color(0xFF17161C), Color(0xFF0C0C10)]
              : const [Color(0xFF111117), Color(0xFF0A0A0E)],
        ),
        border: Border.all(
          color: borderColor ?? GtdColors.borderSubtle,
          width: 0.9,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          children: [
            // Subtle top-lit hairline reflection
            Positioned(
              top: 0,
              left: 20,
              right: 20,
              child: Container(
                height: 0.8,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      (borderColor ?? GtdColors.borderTopLit),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

class GtdSectionHeader extends StatelessWidget {
  const GtdSectionHeader({
    super.key,
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: GtdText.label()),
        if (trailing != null) trailing!,
      ],
    );
  }
}
