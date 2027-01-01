import 'package:flutter/material.dart';

/// The same look as the web app: white pages, light grey menus and fields, and
/// black main buttons. Colour only marks a status.
ThemeData appTheme(Brightness brightness) {
  final colors = brightness == Brightness.light ? _light : _dark;
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  final line = BorderSide(color: colors.outlineVariant);
  // A minimum height, not a fixed one, so large text still fits.
  const buttonSize = Size(64, 48);

  UnderlineInputBorder field(BorderSide side) => UnderlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: side,
  );

  final base = ThemeData(colorScheme: colors);
  final text = base.textTheme;
  final buttonText = text.labelLarge?.copyWith(
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
  return base.copyWith(
    scaffoldBackgroundColor: colors.surface,
    textTheme: text.copyWith(
      headlineSmall: text.headlineSmall?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      bodySmall: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      scrolledUnderElevation: 0,
      centerTitle: false,
      shape: Border(bottom: line),
      titleTextStyle: text.titleLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: colors.onSurface,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      dividerHeight: 0,
      labelColor: colors.onSurface,
      unselectedLabelColor: colors.onSurfaceVariant,
      indicatorColor: colors.onSurface,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surfaceContainerLow,
      indicatorColor: colors.surfaceContainerHighest,
      elevation: 0,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected)
              ? colors.onSurface
              : colors.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return text.labelMedium?.copyWith(
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? colors.onSurface : colors.onSurfaceVariant,
        );
      }),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: line,
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: colors.onSurfaceVariant,
      titleTextStyle: text.bodyLarge?.copyWith(
        fontWeight: FontWeight.w500,
        color: colors.onSurface,
      ),
      subtitleTextStyle: text.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainer,
      enabledBorder: field(BorderSide.none),
      disabledBorder: field(BorderSide.none),
      focusedBorder: field(BorderSide(color: colors.onSurface, width: 2)),
      errorBorder: field(BorderSide(color: colors.error)),
      focusedErrorBorder: field(BorderSide(color: colors.error, width: 2)),
      errorMaxLines: 4,
      helperMaxLines: 4,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: colors.surface,
      selectedColor: colors.surfaceContainerHighest,
      side: line,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: shape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        // Also stands out on a coloured card.
        backgroundColor: colors.surface,
        minimumSize: buttonSize,
        shape: shape,
        side: line,
        textStyle: buttonText,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: colors.surface),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

// The containers colour the tags and notices: primary is good, secondary is
// waiting or information, tertiary is a warning.
final _light =
    ColorScheme.fromSeed(
      seedColor: const Color(0xFF0B6BCB),
      dynamicSchemeVariant: DynamicSchemeVariant.neutral,
    ).copyWith(
      primary: const Color(0xFF171717),
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFE3F5E9),
      onPrimaryContainer: const Color(0xFF17693A),
      secondaryContainer: const Color(0xFFE6F1FC),
      onSecondaryContainer: const Color(0xFF0A4B8F),
      tertiaryContainer: const Color(0xFFFDF2D8),
      onTertiaryContainer: const Color(0xFF8A4B00),
      error: const Color(0xFFB42318),
      onError: Colors.white,
      errorContainer: const Color(0xFFFDEBE9),
      onErrorContainer: const Color(0xFFB42318),
      surface: Colors.white,
      onSurface: const Color(0xFF171717),
      onSurfaceVariant: const Color(0xFF5C5C5C),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF8F8F8),
      surfaceContainer: const Color(0xFFF3F3F3),
      surfaceContainerHigh: const Color(0xFFEEEEEE),
      surfaceContainerHighest: const Color(0xFFE8E8E8),
      outline: const Color(0xFF8F8F8F),
      outlineVariant: const Color(0xFFE6E6E6),
      surfaceTint: Colors.transparent,
    );

final _dark =
    ColorScheme.fromSeed(
      seedColor: const Color(0xFF0B6BCB),
      brightness: Brightness.dark,
      dynamicSchemeVariant: DynamicSchemeVariant.neutral,
    ).copyWith(
      primary: const Color(0xFFF3F3F3),
      onPrimary: const Color(0xFF171717),
      primaryContainer: const Color(0xFF173A25),
      onPrimaryContainer: const Color(0xFF9BE0B4),
      secondaryContainer: const Color(0xFF15324F),
      onSecondaryContainer: const Color(0xFFA9D2FA),
      tertiaryContainer: const Color(0xFF43300F),
      onTertiaryContainer: const Color(0xFFF5CF83),
      error: const Color(0xFFF59A90),
      onError: const Color(0xFF45100B),
      errorContainer: const Color(0xFF4C1B16),
      onErrorContainer: const Color(0xFFFBC4BD),
      surface: const Color(0xFF171717),
      onSurface: const Color(0xFFF3F3F3),
      onSurfaceVariant: const Color(0xFFB0B0B0),
      surfaceContainerLowest: const Color(0xFF111111),
      surfaceContainerLow: const Color(0xFF1F1F1F),
      surfaceContainer: const Color(0xFF282828),
      surfaceContainerHigh: const Color(0xFF303030),
      surfaceContainerHighest: const Color(0xFF3A3A3A),
      outline: const Color(0xFF858585),
      outlineVariant: const Color(0xFF363636),
      surfaceTint: Colors.transparent,
    );
