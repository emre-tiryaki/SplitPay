import 'package:flutter/material.dart';

const saffron = Color(0xFFF2B632);
const _onSaffron = Color(0xFF2B1F00);

/// Colours with a meaning that Material's scheme has no slot for.
@immutable
class SplitColors extends ThemeExtension<SplitColors> {
  const SplitColors({required this.paper, required this.owe, required this.owed});

  /// Slips and form fields; the scaffold behind it is the table.
  final Color paper;
  final Color owe;
  final Color owed;

  Color forBalance(int amount, Color neutral) => amount == 0 ? neutral : (amount > 0 ? owed : owe);

  @override
  SplitColors copyWith({Color? paper, Color? owe, Color? owed}) =>
      SplitColors(paper: paper ?? this.paper, owe: owe ?? this.owe, owed: owed ?? this.owed);

  @override
  SplitColors lerp(SplitColors? other, double t) => other == null
      ? this
      : SplitColors(
          paper: Color.lerp(paper, other.paper, t)!,
          owe: Color.lerp(owe, other.owe, t)!,
          owed: Color.lerp(owed, other.owed, t)!,
        );
}

extension ThemeContext on BuildContext {
  ColorScheme get scheme => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  SplitColors get split => Theme.of(this).extension<SplitColors>()!;
}

/// White text on each of these passes WCAG AA.
const avatarColors = [
  Color(0xFF0B4F5C),
  Color(0xFF8A3B12),
  Color(0xFF5B3A86),
  Color(0xFF276B43),
  Color(0xFF9C2F55),
  Color(0xFF2F4F9E),
  Color(0xFF6B5A00),
  Color(0xFF4A4F57),
];

ThemeData buildTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final table = light ? const Color(0xFFDFE9E8) : const Color(0xFF0E2126);
  final paper = light ? Colors.white : const Color(0xFF17313A);
  final ink = light ? const Color(0xFF12282E) : const Color(0xFFE6F0F1);
  final muted = light ? const Color(0xFF4A6168) : const Color(0xFFA3B9BE);
  final petrol = light ? const Color(0xFF0B4F5C) : const Color(0xFF7CC4CF);
  final onPetrol = light ? Colors.white : const Color(0xFF062A31);
  final line = light ? const Color(0xFFB7CBCB) : const Color(0xFF2C4A53);
  final colors = SplitColors(
    paper: paper,
    owe: light ? const Color(0xFFA93A1E) : const Color(0xFFFF9C80),
    owed: light ? const Color(0xFF276B43) : const Color(0xFF7FCF9F),
  );

  final scheme = ColorScheme(
    brightness: brightness,
    primary: petrol,
    onPrimary: onPetrol,
    primaryContainer: light ? const Color(0xFFC3DADB) : const Color(0xFF23505B),
    onPrimaryContainer: ink,
    secondary: saffron,
    onSecondary: _onSaffron,
    secondaryContainer: light ? const Color(0xFFC3DADB) : const Color(0xFF23505B),
    onSecondaryContainer: ink,
    error: colors.owe,
    onError: light ? Colors.white : const Color(0xFF3B0D00),
    surface: table,
    onSurface: ink,
    onSurfaceVariant: muted,
    surfaceContainerLowest: paper,
    surfaceContainerLow: paper,
    surfaceContainer: paper,
    surfaceContainerHigh: paper,
    surfaceContainerHighest: paper,
    outline: muted,
    outlineVariant: line,
    inverseSurface: light ? const Color(0xFF12282E) : const Color(0xFFE6F0F1),
    onInverseSurface: light ? Colors.white : const Color(0xFF12282E),
  );

  final base = ThemeData(brightness: brightness, fontFamily: 'Familjen Grotesk', colorScheme: scheme);
  TextStyle style(double size, FontWeight weight, {double height = 1.35, double spacing = 0}) =>
      TextStyle(fontSize: size, fontWeight: weight, height: height, letterSpacing: spacing);
  final text = base.textTheme.merge(
    TextTheme(
      displaySmall: style(42, FontWeight.w700, height: 1.05, spacing: -1),
      headlineMedium: style(30, FontWeight.w700, height: 1.12, spacing: -.6),
      titleLarge: style(22, FontWeight.w700, height: 1.2, spacing: -.3),
      titleMedium: style(17, FontWeight.w600),
      titleSmall: style(15, FontWeight.w600),
      bodyLarge: style(17, FontWeight.w400),
      bodyMedium: style(15, FontWeight.w400),
      bodySmall: style(13.5, FontWeight.w400),
      labelLarge: style(16, FontWeight.w600, height: 1.2),
      labelMedium: style(13.5, FontWeight.w500, height: 1.2),
      labelSmall: style(13, FontWeight.w500, height: 1.2),
    ),
  );

  const buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10)));
  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: color, width: width),
  );

  return base.copyWith(
    extensions: [colors],
    textTheme: text,
    scaffoldBackgroundColor: table,
    dividerTheme: DividerThemeData(color: line, space: 1, thickness: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: table,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(color: ink, fontFamily: 'Familjen Grotesk'),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: buttonShape,
        side: BorderSide(color: petrol),
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: saffron,
      foregroundColor: _onSaffron,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: buttonShape,
      extendedTextStyle: text.labelLarge,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: paper,
      border: border(line),
      enabledBorder: border(line),
      focusedBorder: border(petrol, 2),
      errorBorder: border(colors.owe),
      focusedErrorBorder: border(colors.owe, 2),
      errorMaxLines: 3,
      helperMaxLines: 3,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: paper,
      selectedColor: petrol,
      side: BorderSide(color: line),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
      labelStyle: text.labelMedium?.copyWith(color: ink, fontFamily: 'Familjen Grotesk'),
      secondaryLabelStyle: text.labelMedium?.copyWith(color: onPetrol, fontFamily: 'Familjen Grotesk'),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: paper,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
      elevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: buttonShape,
      contentTextStyle: text.bodyMedium?.copyWith(
        color: scheme.onInverseSurface,
        fontFamily: 'Familjen Grotesk',
      ),
    ),
  );
}
