import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Paleta "diário de cultivo"
abstract final class AppColors {
  static const paper = Color(0xFFEFE7D8);
  static const card = Color(0xFFF8F3EA);
  static const ink = Color(0xFF1F1E1B);
  static const pink = Color(0xFFE8508E);
  static const green = Color(0xFF4F7A57);
  static const textSecondary = Color(0xFF6B655A);
  static const border = Color(0xFFDDD2BF);
  static const switchOff = Color(0xFFE0D4BF);
  static const navigationBar = Color(0xFFEBE2D1);
  static const navigationBorder = Color(0xFFD8CCB6);
}

abstract final class AppTextStyles {
  // Logo "estufa" com sombra verde deslocada
  static TextStyle logo({double fontSize = 58}) => GoogleFonts.shrikhand(
    fontSize: fontSize,
    height: 1,
    color: AppColors.pink,
    shadows: const [Shadow(offset: Offset(3, 3), color: AppColors.green)],
  );

  // Títulos e números grandes com sombra rosa deslocada
  static TextStyle display({double fontSize = 40, double shadowOffset = 3}) =>
      GoogleFonts.archivoBlack(
        fontSize: fontSize,
        height: 1,
        color: AppColors.ink,
        shadows: [
          Shadow(
            offset: Offset(shadowOffset, shadowOffset),
            color: AppColors.pink,
          ),
        ],
      );

  static TextStyle handwritten({double fontSize = 21}) => GoogleFonts.caveat(
    fontSize: fontSize,
    height: 1.15,
    fontWeight: FontWeight.w500,
    color: const Color(0xFF4A463F),
  );

  // Rótulos em CAIXA ALTA com espaçamento largo
  static TextStyle label({Color color = AppColors.textSecondary}) => TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.2,
    color: color,
  );
}

abstract final class AppTheme {
  static final light = ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      primary: AppColors.pink,
      onPrimary: AppColors.card,
      secondary: AppColors.green,
      onSecondary: AppColors.card,
      surface: AppColors.paper,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      outlineVariant: AppColors.border,
    ),
    scaffoldBackgroundColor: AppColors.paper,
    dividerColor: AppColors.border,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.navigationBar,
      indicatorColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.pink
              : AppColors.ink,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: states.contains(WidgetState.selected)
              ? AppColors.pink
              : AppColors.ink,
        ),
      ),
    ),
  );
}
