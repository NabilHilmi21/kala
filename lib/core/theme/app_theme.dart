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
    required this.darkSurface,
    required this.darkSurfaceMuted,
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
  final Color darkSurface;
  final Color darkSurfaceMuted;

  static const light = KalaSemanticColors(
    critical: Color(0xFFD93025),
    criticalSurface: Color(0xFFFCE8E6),
    upcoming: Color(0xFFE37400),
    upcomingSurface: Color(0xFFFEF3E0),
    later: Color(0xFF1A73E8),
    laterSurface: Color(0xFFE8F0FE),
    noDueDate: Color(0xFF5F6368),
    noDueDateSurface: Color(0xFFF1F3F4),
    success: Color(0xFF188038),
    successSurface: Color(0xFFE6F4EA),
    border: Color(0xFFE4E7EE),
    darkSurface: Color(0xFF111418),
    darkSurfaceMuted: Color(0xFF1E222A),
  );

  static const dark = KalaSemanticColors(
    critical: Color(0xFFF28B82),
    criticalSurface: Color(0xFF3C1A1A),
    upcoming: Color(0xFFFDD663),
    upcomingSurface: Color(0xFF352812),
    later: Color(0xFF8AB4F8),
    laterSurface: Color(0xFF172742),
    noDueDate: Color(0xFF9AA0A6),
    noDueDateSurface: Color(0xFF232730),
    success: Color(0xFF81C995),
    successSurface: Color(0xFF162F1F),
    border: Color(0xFF2A2F3A),
    darkSurface: Color(0xFF161A22),
    darkSurfaceMuted: Color(0xFF222834),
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
    Color? darkSurface,
    Color? darkSurfaceMuted,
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
      darkSurface: darkSurface ?? this.darkSurface,
      darkSurfaceMuted: darkSurfaceMuted ?? this.darkSurfaceMuted,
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
      darkSurface: Color.lerp(darkSurface, other.darkSurface, t)!,
      darkSurfaceMuted: Color.lerp(darkSurfaceMuted, other.darkSurfaceMuted, t)!,
    );
  }
}

/// Google-inspired Material 3 theme pairing crisp white cards,
/// deep obsidian accent cards, and vibrant Google blue primary actions.
class AppTheme {
  const AppTheme._();

  static const Color _lightPrimary = Color(0xFF1A73E8);
  static const Color _darkPrimary = Color(0xFF669DF6);

  static ThemeData get light {
    const scheme = ColorScheme.light(
      primary: _lightPrimary,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFE8F0FE),
      onPrimaryContainer: Color(0xFF174EA6),
      secondary: Color(0xFF111418),
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFE8EDF5),
      onSecondaryContainer: Color(0xFF111418),
      surface: Color(0xFFF4F6FA),
      onSurface: Color(0xFF111418),
      onSurfaceVariant: Color(0xFF666C75),
      surfaceContainerLowest: Color(0xFFFFFFFF),
      surfaceContainerLow: Color(0xFFFFFFFF),
      surfaceContainer: Color(0xFFEDF0F5),
      surfaceContainerHigh: Color(0xFFE3E7F0),
      outline: Color(0xFFD0D5DD),
      outlineVariant: Color(0xFFE6E9F0),
      error: Color(0xFFD93025),
    );
    return _buildTheme(scheme, KalaSemanticColors.light);
  }

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: _darkPrimary,
      onPrimary: Color(0xFF0A1E42),
      primaryContainer: Color(0xFF173059),
      onPrimaryContainer: Color(0xFFD2E3FC),
      secondary: Color(0xFFE8EAED),
      onSecondary: Color(0xFF111418),
      secondaryContainer: Color(0xFF232936),
      onSecondaryContainer: Color(0xFFE8EAED),
      surface: Color(0xFF0D1016),
      onSurface: Color(0xFFF1F3F6),
      onSurfaceVariant: Color(0xFF9AA0A6),
      surfaceContainerLowest: Color(0xFF161A22),
      surfaceContainerLow: Color(0xFF181C25),
      surfaceContainer: Color(0xFF202531),
      surfaceContainerHigh: Color(0xFF282F3D),
      outline: Color(0xFF3A4150),
      outlineVariant: Color(0xFF262B36),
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
          letterSpacing: -0.4,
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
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
        indicatorColor: scheme.primaryContainer,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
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
        selectedColor: scheme.primary,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
