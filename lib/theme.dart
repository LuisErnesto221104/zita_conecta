import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _fontFamily = 'PlusJakartaSans';

// Paleta minimalista cálida (100% libre de azules):
// Terracota tostado, carbón espresso y crema piedra.
const _espresso = Color(0xFF1C1917);
const _warmGray = Color(0xFF78716C);
const _terracotta = Color(0xFFC2410C);
const _terracottaDeep = Color(0xFF9A3412);
const _terracottaSoft = Color(0xFFFFF1E6);
const _creamBackground = Color(0xFFFAF8F5);
const _surface = Color(0xFFFFFFFF);
const _sandSubtle = Color(0xFFF4F0EA);
const _warmBorder = Color(0xFFE7E2DA);
const _error = Color(0xFFB91C1C);
const _errorSoft = Color(0xFFFEF2F2);

final _colorScheme = ColorScheme.fromSeed(
  seedColor: _terracotta,
  brightness: Brightness.light,
).copyWith(
  primary: _terracotta,
  onPrimary: Colors.white,
  primaryContainer: _terracottaSoft,
  onPrimaryContainer: const Color(0xFF7C2D12),
  secondary: _terracottaDeep,
  onSecondary: Colors.white,
  secondaryContainer: _terracottaSoft,
  onSecondaryContainer: const Color(0xFF7C2D12),
  tertiary: const Color(0xFF57534E),
  onTertiary: Colors.white,
  tertiaryContainer: _sandSubtle,
  onTertiaryContainer: _espresso,
  surface: _surface,
  onSurface: _espresso,
  onSurfaceVariant: _warmGray,
  surfaceContainerLowest: _surface,
  surfaceContainerLow: _creamBackground,
  surfaceContainer: _sandSubtle,
  outline: const Color(0xFFD6D0C4),
  outlineVariant: _warmBorder,
  error: _error,
  onError: Colors.white,
  errorContainer: _errorSoft,
  onErrorContainer: const Color(0xFF7F1D1D),
);

const _textTheme = TextTheme(
  displaySmall: TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.8,
    height: 1.2,
    color: _espresso,
  ),
  headlineMedium: TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    height: 1.25,
    color: _espresso,
  ),
  headlineSmall: TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.3,
    color: _espresso,
  ),
  titleLarge: TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    height: 1.35,
    color: _espresso,
  ),
  titleMedium: TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.15,
    height: 1.4,
    color: _espresso,
  ),
  titleSmall: TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    height: 1.4,
    color: _espresso,
  ),
  bodyLarge: TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: _espresso,
  ),
  bodyMedium: TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: _espresso,
  ),
  bodySmall: TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: _warmGray,
  ),
  labelLarge: TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    color: _espresso,
  ),
  labelMedium: TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
    color: _warmGray,
  ),
);

final theme = ThemeData(
  useMaterial3: true,
  fontFamily: _fontFamily,
  colorScheme: _colorScheme,
  textTheme: _textTheme,
  scaffoldBackgroundColor: _creamBackground,
  dividerColor: _warmBorder,
  dividerTheme: const DividerThemeData(
    color: _warmBorder,
    thickness: 1,
    space: 1,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: _surface,
    foregroundColor: _espresso,
    systemOverlayStyle: SystemUiOverlayStyle.dark,
    titleTextStyle: TextStyle(
      fontFamily: _fontFamily,
      fontSize: 17,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
      color: _espresso,
    ),
    iconTheme: IconThemeData(color: _espresso, size: 21),
    actionsIconTheme: IconThemeData(color: _espresso, size: 21),
    centerTitle: false,
    elevation: 0,
    scrolledUnderElevation: 0,
    surfaceTintColor: Colors.transparent,
    shape: Border(bottom: BorderSide(color: _warmBorder)),
  ),
  tabBarTheme: const TabBarThemeData(
    labelColor: _terracotta,
    unselectedLabelColor: _warmGray,
    indicatorColor: _terracotta,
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
      side: const BorderSide(color: _warmBorder),
      borderRadius: BorderRadius.circular(16),
    ),
  ),
  listTileTheme: const ListTileThemeData(
    iconColor: _warmGray,
    textColor: _espresso,
    titleTextStyle: TextStyle(
      fontFamily: _fontFamily,
      fontSize: 14.5,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.15,
      color: _espresso,
    ),
    subtitleTextStyle: TextStyle(
      fontFamily: _fontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w400,
      height: 1.4,
      color: _warmGray,
    ),
  ),
  inputDecorationTheme: InputDecorationThemeData(
    filled: true,
    fillColor: _surface,
    hintStyle: const TextStyle(color: _warmGray, fontSize: 14),
    labelStyle: const TextStyle(
      color: _warmGray,
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    floatingLabelStyle: const TextStyle(
      color: _terracotta,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    prefixIconColor: _warmGray,
    suffixIconColor: _warmGray,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: _outline(_warmBorder),
    enabledBorder: _outline(_warmBorder),
    focusedBorder: _outline(_terracotta, width: 1.5),
    errorBorder: _outline(_error),
    focusedErrorBorder: _outline(_error, width: 1.5),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: _terracotta,
      foregroundColor: Colors.white,
      disabledBackgroundColor: _sandSubtle,
      disabledForegroundColor: _warmGray,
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
      backgroundColor: _terracotta,
      foregroundColor: Colors.white,
      disabledBackgroundColor: _sandSubtle,
      disabledForegroundColor: _warmGray,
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
      foregroundColor: _espresso,
      minimumSize: const Size(0, 46),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      side: const BorderSide(color: _warmBorder),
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
      foregroundColor: _terracottaDeep,
      textStyle: const TextStyle(
        fontFamily: _fontFamily,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: _sandSubtle,
    selectedColor: _terracottaSoft,
    side: const BorderSide(color: _warmBorder),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    labelStyle: const TextStyle(
      fontFamily: _fontFamily,
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
      color: _espresso,
    ),
  ),
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: _terracotta,
    foregroundColor: Colors.white,
    elevation: 1,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: _terracotta,
    linearTrackColor: _sandSubtle,
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: _surface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: _warmBorder),
      borderRadius: BorderRadius.circular(20),
    ),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: _espresso,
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
