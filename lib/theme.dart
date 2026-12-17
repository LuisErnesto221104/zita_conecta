import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _fontFamily = 'PlusJakartaSans';

// Paleta minimalista: grafito neutro, blanco piedra y acento salvia/pino sobrio.
const _charcoal = Color(0xFF111827);
const _slate = Color(0xFF64748B);
const _accent = Color(0xFF0F766E);
const _accentSoft = Color(0xFFECFDF5);
const _background = Color(0xFFF8FAFC);
const _surface = Color(0xFFFFFFFF);
const _surfaceSubtle = Color(0xFFF1F5F9);
const _border = Color(0xFFE2E8F0);
const _error = Color(0xFFDC2626);
const _errorSoft = Color(0xFFFEF2F2);

final _colorScheme = ColorScheme.fromSeed(
  seedColor: _accent,
  brightness: Brightness.light,
).copyWith(
  primary: _charcoal,
  onPrimary: Colors.white,
  primaryContainer: _surfaceSubtle,
  onPrimaryContainer: _charcoal,
  secondary: _accent,
  onSecondary: Colors.white,
  secondaryContainer: _accentSoft,
  onSecondaryContainer: const Color(0xFF064E3B),
  tertiary: const Color(0xFF334155),
  onTertiary: Colors.white,
  tertiaryContainer: _surfaceSubtle,
  onTertiaryContainer: _charcoal,
  surface: _surface,
  onSurface: _charcoal,
  onSurfaceVariant: _slate,
  surfaceContainerLowest: _surface,
  surfaceContainerLow: _background,
  surfaceContainer: _surfaceSubtle,
  outline: const Color(0xFFCBD5E1),
  outlineVariant: _border,
  error: _error,
  onError: Colors.white,
  errorContainer: _errorSoft,
  onErrorContainer: const Color(0xFF991B1B),
);

const _textTheme = TextTheme(
  displaySmall: TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.8,
    height: 1.2,
    color: _charcoal,
  ),
  headlineMedium: TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    height: 1.25,
    color: _charcoal,
  ),
  headlineSmall: TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.3,
    color: _charcoal,
  ),
  titleLarge: TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    height: 1.35,
    color: _charcoal,
  ),
  titleMedium: TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.15,
    height: 1.4,
    color: _charcoal,
  ),
  titleSmall: TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    height: 1.4,
    color: _charcoal,
  ),
  bodyLarge: TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: _charcoal,
  ),
  bodyMedium: TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: _charcoal,
  ),
  bodySmall: TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: _slate,
  ),
  labelLarge: TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    color: _charcoal,
  ),
  labelMedium: TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
    color: _slate,
  ),
);

final theme = ThemeData(
  useMaterial3: true,
  fontFamily: _fontFamily,
  colorScheme: _colorScheme,
  textTheme: _textTheme,
  scaffoldBackgroundColor: _background,
  dividerColor: _border,
  dividerTheme: const DividerThemeData(
    color: _border,
    thickness: 1,
    space: 1,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: _surface,
    foregroundColor: _charcoal,
    systemOverlayStyle: SystemUiOverlayStyle.dark,
    titleTextStyle: TextStyle(
      fontFamily: _fontFamily,
      fontSize: 17,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
      color: _charcoal,
    ),
    iconTheme: IconThemeData(color: _charcoal, size: 21),
    actionsIconTheme: IconThemeData(color: _charcoal, size: 21),
    centerTitle: false,
    elevation: 0,
    scrolledUnderElevation: 0,
    surfaceTintColor: Colors.transparent,
    shape: Border(bottom: BorderSide(color: _border)),
  ),
  tabBarTheme: const TabBarThemeData(
    labelColor: _charcoal,
    unselectedLabelColor: _slate,
    indicatorColor: _charcoal,
    dividerColor: Colors.transparent,
    labelStyle: TextStyle(
      fontFamily: _fontFamily,
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
    ),
    unselectedLabelStyle: TextStyle(
      fontFamily: _fontFamily,
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
    ),
  ),
  cardTheme: CardThemeData(
    color: _surface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: _border),
      borderRadius: BorderRadius.circular(16),
    ),
  ),
  listTileTheme: const ListTileThemeData(
    iconColor: _slate,
    textColor: _charcoal,
    titleTextStyle: TextStyle(
      fontFamily: _fontFamily,
      fontSize: 14.5,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.15,
      color: _charcoal,
    ),
    subtitleTextStyle: TextStyle(
      fontFamily: _fontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w400,
      height: 1.4,
      color: _slate,
    ),
  ),
  inputDecorationTheme: InputDecorationThemeData(
    filled: true,
    fillColor: _surface,
    hintStyle: const TextStyle(color: _slate, fontSize: 14),
    labelStyle: const TextStyle(
      color: _slate,
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    floatingLabelStyle: const TextStyle(
      color: _charcoal,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    prefixIconColor: _slate,
    suffixIconColor: _slate,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: _outline(_border),
    enabledBorder: _outline(_border),
    focusedBorder: _outline(_charcoal, width: 1.4),
    errorBorder: _outline(_error),
    focusedErrorBorder: _outline(_error, width: 1.4),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: _charcoal,
      foregroundColor: Colors.white,
      disabledBackgroundColor: _surfaceSubtle,
      disabledForegroundColor: _slate,
      elevation: 0,
      minimumSize: const Size(0, 46),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      textStyle: const TextStyle(
        fontFamily: _fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      elevation: 0,
      minimumSize: const Size(0, 46),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      textStyle: const TextStyle(
        fontFamily: _fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: _charcoal,
      minimumSize: const Size(0, 46),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      side: const BorderSide(color: _border),
      textStyle: const TextStyle(
        fontFamily: _fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: _charcoal,
      textStyle: const TextStyle(
        fontFamily: _fontFamily,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: _surfaceSubtle,
    selectedColor: _accentSoft,
    side: const BorderSide(color: _border),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    labelStyle: const TextStyle(
      fontFamily: _fontFamily,
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
      color: _charcoal,
    ),
  ),
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: _charcoal,
    foregroundColor: Colors.white,
    elevation: 1,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: _accent,
    linearTrackColor: _surfaceSubtle,
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: _surface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: _border),
      borderRadius: BorderRadius.circular(20),
    ),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: _charcoal,
    elevation: 0,
    contentTextStyle: const TextStyle(
      fontFamily: _fontFamily,
      color: Colors.white,
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  ),
);

OutlineInputBorder _outline(Color color, {double width = 1}) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color, width: width),
  );
}
