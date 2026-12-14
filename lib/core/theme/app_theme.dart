import 'package:material_ui/material_ui.dart';

/// Semantic color tokens for urgency states and status badges.
@immutable
class KalaSemanticColors extends ThemeExtension<KalaSemanticColors> {
  const KalaSemanticColors({
    required this.critical,
    required this.criticalSurface,
    required this.upcoming,
    required this.upcomingSurface,
    required this.later,
    required this.laterSurface,
    required this.noDueDate,
    required this.noDueDateSurface,
    required this.success,
    required this.successSurface,
    required this.border,
  });

  final Color critical;
  final Color criticalSurface;
  final Color upcoming;
  final Color upcomingSurface;
  final Color later;
  final Color laterSurface;
  final Color noDueDate;
  final Color noDueDateSurface;
  final Color success;
  final Color successSurface;
  final Color border;

  static const light = KalaSemanticColors(
    critical: Color(0xFFC5221F),
    criticalSurface: Color(0xFFFCE8E6),
    upcoming: Color(0xFFB06000),
    upcomingSurface: Color(0xFFFEF7E0),
    later: Color(0xFF137333),
    laterSurface: Color(0xFFE6F4EA),
    noDueDate: Color(0xFF5F6368),
    noDueDateSurface: Color(0xFFF1F3F4),
    success: Color(0xFF137333),
    successSurface: Color(0xFFE6F4EA),
    border: Color(0xFFE0E3EB),
  );

  static const dark = KalaSemanticColors(
    critical: Color(0xFFF28B82),
    criticalSurface: Color(0xFF3C1A1A),
    upcoming: Color(0xFFFDD663),
    upcomingSurface: Color(0xFF342A14),
    later: Color(0xFF81C995),
    laterSurface: Color(0xFF162F1F),
    noDueDate: Color(0xFF9AA0A6),
    noDueDateSurface: Color(0xFF232730),
    success: Color(0xFF81C995),
    successSurface: Color(0xFF162F1F),
    border: Color(0xFF2B303A),
  );

  @override
  KalaSemanticColors copyWith({
    Color? critical,
    Color? criticalSurface,
    Color? upcoming,
    Color? upcomingSurface,
    Color? later,
    Color? laterSurface,
    Color? noDueDate,
    Color? noDueDateSurface,
    Color? success,
    Color? successSurface,
    Color? border,
  }) {
    return KalaSemanticColors(
      critical: critical ?? this.critical,
      criticalSurface: criticalSurface ?? this.criticalSurface,
      upcoming: upcoming ?? this.upcoming,
      upcomingSurface: upcomingSurface ?? this.upcomingSurface,
      later: later ?? this.later,
      laterSurface: laterSurface ?? this.laterSurface,
      noDueDate: noDueDate ?? this.noDueDate,
      noDueDateSurface: noDueDateSurface ?? this.noDueDateSurface,
      success: success ?? this.success,
      successSurface: successSurface ?? this.successSurface,
      border: border ?? this.border,
    );
  }

  @override
  KalaSemanticColors lerp(
    covariant ThemeExtension<KalaSemanticColors>? other,
    double t,
  ) {
    if (other is! KalaSemanticColors) return this;
    return KalaSemanticColors(
      critical: Color.lerp(critical, other.critical, t)!,
      criticalSurface: Color.lerp(criticalSurface, other.criticalSurface, t)!,
      upcoming: Color.lerp(upcoming, other.upcoming, t)!,
      upcomingSurface: Color.lerp(upcomingSurface, other.upcomingSurface, t)!,
      later: Color.lerp(later, other.later, t)!,
      laterSurface: Color.lerp(laterSurface, other.laterSurface, t)!,
      noDueDate: Color.lerp(noDueDate, other.noDueDate, t)!,
      noDueDateSurface:
          Color.lerp(noDueDateSurface, other.noDueDateSurface, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      border: Color.lerp(border, other.border, t)!,
    );
  }
}

/// Google Material 3 inspired theme with soft canvas, crisp elevated cards,
/// restrained crimson accent, and rounded pill geometry.
class AppTheme {
  const AppTheme._();

  static const Color _lightPrimary = Color(0xFFB3261E);
  static const Color _darkPrimary = Color(0xFFF28B82);

  static ThemeData get light {
    const scheme = ColorScheme.light(
      primary: _lightPrimary,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFFCE8E6),
      onPrimaryContainer: Color(0xFF7A1511),
      secondary: Color(0xFF444746),
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFE8EDF5),
      onSecondaryContainer: Color(0xFF1F242D),
      surface: Color(0xFFF4F6FA),
      onSurface: Color(0xFF1F1F1F),
      onSurfaceVariant: Color(0xFF5F6368),
      surfaceContainerLowest: Color(0xFFFFFFFF),
      surfaceContainerLow: Color(0xFFFFFFFF),
      surfaceContainer: Color(0xFFEDF1F7),
      surfaceContainerHigh: Color(0xFFE3E8F0),
      outline: Color(0xFFC4C7C5),
      outlineVariant: Color(0xFFE1E5EC),
      error: Color(0xFFC5221F),
    );
    return _buildTheme(scheme, KalaSemanticColors.light);
  }

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: _darkPrimary,
      onPrimary: Color(0xFF3E0A08),
      primaryContainer: Color(0xFF531A18),
      onPrimaryContainer: Color(0xFFFFDAD6),
      secondary: Color(0xFFC4C7C5),
      onSecondary: Color(0xFF1F1F1F),
      secondaryContainer: Color(0xFF262D3A),
      onSecondaryContainer: Color(0xFFE3E8F0),
      surface: Color(0xFF0F1218),
      onSurface: Color(0xFFE8EAED),
      onSurfaceVariant: Color(0xFF9AA0A6),
      surfaceContainerLowest: Color(0xFF171B23),
      surfaceContainerLow: Color(0xFF191E27),
      surfaceContainer: Color(0xFF212632),
      surfaceContainerHigh: Color(0xFF29303E),
      outline: Color(0xFF3C4352),
      outlineVariant: Color(0xFF272C37),
      error: Color(0xFFF28B82),
    );
    return _buildTheme(scheme, KalaSemanticColors.dark);
  }

  static TextStyle tabularCountdownStyle(TextStyle base) {
    return base.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData _buildTheme(
    ColorScheme scheme,
    KalaSemanticColors semantics,
  ) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [semantics],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 64,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.75),
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 54),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          backgroundColor: scheme.surfaceContainerLowest,
          side: BorderSide(color: scheme.outlineVariant),
          shape: const StadiumBorder(),
          foregroundColor: scheme.onSurface,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 2,
        highlightElevation: 4,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: const StadiumBorder(),
        extendedPadding: const EdgeInsets.symmetric(horizontal: 22),
        extendedTextStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 76,
        elevation: 0,
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surfaceContainerLowest,
        selectedColor: scheme.secondaryContainer,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        labelStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const CircleBorder(),
        side: BorderSide(color: scheme.outline, width: 1.8),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }
}

extension KalaThemeContext on BuildContext {
  KalaSemanticColors get kalaColors =>
      Theme.of(this).extension<KalaSemanticColors>() ??
      KalaSemanticColors.light;
}
