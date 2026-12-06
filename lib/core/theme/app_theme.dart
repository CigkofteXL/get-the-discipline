import 'package:flutter/material.dart';

class GtdColors {
  static const Color bg = Color(0xFF070709);
  static const Color surface = Color(0xFF111116);
  static const Color surfaceElevated = Color(0xFF17171F);
  static const Color surfaceHighlight = Color(0xFF1F1F2A);
  static const Color border = Color(0xFF242430);
  static const Color borderStrong = Color(0xFF343445);

  static const Color textPrimary = Color(0xFFF4F4F8);
  static const Color textSecondary = Color(0xFF9090A0);
  static const Color textMuted = Color(0xFF5D5D6E);

  static const Color gold = Color(0xFFD6A85C);
  static const Color emerald = Color(0xFF22C55E);
  static const Color danger = Color(0xFFE11D48);
  static const Color blue = Color(0xFF60A5FA);
}

ThemeData buildGtdTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: GtdColors.bg,
    colorScheme: const ColorScheme.dark(
      surface: GtdColors.surface,
      primary: GtdColors.textPrimary,
      onPrimary: GtdColors.bg,
      secondary: GtdColors.gold,
      error: GtdColors.danger,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: GtdColors.bg,
      foregroundColor: GtdColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: GtdColors.textPrimary,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.8,
      ),
    ),
    dividerColor: GtdColors.border,
    snackBarTheme: SnackBarThemeData(
      backgroundColor: GtdColors.surfaceElevated,
      contentTextStyle: const TextStyle(
        color: GtdColors.textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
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
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: GtdColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: GtdColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: focusColor ?? GtdColors.gold),
    ),
  );
}

class GtdCard extends StatelessWidget {
  const GtdCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [GtdColors.surfaceElevated, GtdColors.surface],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? GtdColors.border),
      ),
      child: child,
    );
  }
}
