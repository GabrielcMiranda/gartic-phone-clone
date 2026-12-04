import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const Color primary = Color(0xFF1F3A5F);
  static const Color onPrimary = Color(0xFFFFFBF2);
  static const Color accent = Color(0xFFF4C430);
  static const Color onAccent = Color(0xFF1B2A41);
  static const Color accentSoft = Color(0xFFFBEBB5);
  static const Color background = Color(0xFFF6F0E4);
  static const Color surface = Color(0xFFFFFBF2);
  static const Color onSurface = Color(0xFF1B2A41);
  static const Color surfaceVariant = Color(0xFFEFE6D2);
  static const Color muted = Color(0xFF5B6475);
  static const Color outline = Color(0xFFD8CDB4);
  static const Color error = Color(0xFFB3261E);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color alert = Color(0xFFB83C25);
  static const Color online = Color(0xFF2F6F4E);
  static const Color canvas = Color(0xFFFFFFFF);
  static const Color onAvatar = Color(0xFFFFFFFF);

  static const List<Color> avatars = [
    Color(0xFF1F6F8B),
    Color(0xFF8E3B46),
    Color(0xFF5B7B3A),
    Color(0xFF7A4E9C),
    Color(0xFFA0561A),
    Color(0xFF2F6F4E),
    Color(0xFF3E5C76),
    Color(0xFFA3405F),
  ];

  static Color avatarFor(String id) {
    var sum = 0;
    for (final unit in id.codeUnits) {
      sum = (sum * 31 + unit) & 0x7fffffff;
    }
    return avatars[sum % avatars.length];
  }
}

const String titleFont = 'CaveatBrush';
const String bodyFont = 'AtkinsonHyperlegible';
const double appRadius = 16;

TextTheme _buildTextTheme() {
  TextStyle style(
    String family,
    double size, {
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: weight,
    color: AppColors.onSurface,
  );
  return TextTheme(
    displayLarge: style(titleFont, 60),
    displayMedium: style(titleFont, 52),
    displaySmall: style(titleFont, 44),
    headlineLarge: style(titleFont, 38),
    headlineMedium: style(titleFont, 34),
    headlineSmall: style(titleFont, 30),
    titleLarge: style(titleFont, 28),
    titleMedium: style(bodyFont, 18, weight: FontWeight.w700),
    titleSmall: style(bodyFont, 16, weight: FontWeight.w700),
    bodyLarge: style(bodyFont, 18),
    bodyMedium: style(bodyFont, 16),
    bodySmall: style(bodyFont, 14),
    labelLarge: style(bodyFont, 16, weight: FontWeight.w700),
    labelMedium: style(bodyFont, 14, weight: FontWeight.w700),
    labelSmall: style(bodyFont, 12, weight: FontWeight.w700),
  );
}

ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    secondary: AppColors.accent,
    onSecondary: AppColors.onAccent,
    secondaryContainer: AppColors.accentSoft,
    onSecondaryContainer: AppColors.onAccent,
    error: AppColors.error,
    onError: AppColors.onError,
    surface: AppColors.surface,
    onSurface: AppColors.onSurface,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerHighest: AppColors.surfaceVariant,
    outline: AppColors.outline,
    outlineVariant: AppColors.outline,
  );
  final textTheme = _buildTextTheme();
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(appRadius),
  );
  const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
  const minButton = Size(64, 52);
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(appRadius),
    borderSide: BorderSide(color: color, width: width),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: bodyFont,
    scaffoldBackgroundColor: AppColors.background,
    textTheme: textTheme,
    appBarTheme: AppBarThemeData(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: textTheme.titleLarge,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        disabledBackgroundColor: AppColors.outline,
        disabledForegroundColor: AppColors.muted,
        minimumSize: minButton,
        padding: buttonPadding,
        shape: shape,
        textStyle: textTheme.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        disabledForegroundColor: AppColors.muted,
        minimumSize: minButton,
        padding: buttonPadding,
        shape: shape,
        side: const BorderSide(color: AppColors.primary, width: 2),
        textStyle: textTheme.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        shape: shape,
        textStyle: textTheme.labelLarge,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border(AppColors.outline, 1.5),
      enabledBorder: border(AppColors.outline, 1.5),
      focusedBorder: border(AppColors.primary, 2.5),
      errorBorder: border(AppColors.error, 1.5),
      focusedErrorBorder: border(AppColors.error, 2.5),
      disabledBorder: border(AppColors.outline, 1),
      labelStyle: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
      hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(appRadius),
        side: const BorderSide(color: AppColors.outline, width: 1.5),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.accent,
      labelStyle: textTheme.labelMedium?.copyWith(color: AppColors.onAccent),
      side: BorderSide.none,
      shape: shape,
      padding: const EdgeInsets.symmetric(horizontal: 6),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      shape: shape,
      titleTextStyle: textTheme.titleLarge,
      contentTextStyle: textTheme.bodyMedium,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.primary,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: AppColors.onPrimary,
      ),
      behavior: SnackBarBehavior.floating,
      shape: shape,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: AppColors.outline,
    ),
    listTileTheme: ListTileThemeData(
      shape: shape,
      selectedColor: AppColors.primary,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.outline,
      thickness: 1.5,
    ),
  );
}
