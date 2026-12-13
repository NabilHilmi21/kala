import 'package:material_ui/material_ui.dart';

/// Semantic color tokens for urgency buckets and status indicators.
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
    critical: Color(0xFFDC2626),
    criticalSurface: Color(0xFFFEF2F2),
    upcoming: Color(0xFFD97706),
    upcomingSurface: Color(0xFFFFFBEB),
    later: Color(0xFF0F766E),
    laterSurface: Color(0xFFF0FDFA),
    noDueDate: Color(0xFF475569),
    noDueDateSurface: Color(0xFFF1F5F9),
    success: Color(0xFF15803D),
    successSurface: Color(0xFFF0FDF4),
    border: Color(0xFFE2E8F0),
  );

  static const dark = KalaSemanticColors(
    critical: Color(0xFFF87171),
    criticalSurface: Color(0xFF2B1418),
    upcoming: Color(0xFFFBBF24),
    upcomingSurface: Color(0xFF281F11),
    later: Color(0xFF2DD4BF),
    laterSurface: Color(0xFF102624),
    noDueDate: Color(0xFF94A3B8),
    noDueDateSurface: Color(0xFF1E2430),
    success: Color(0xFF4ADE80),
    successSurface: Color(0xFF10261A),
    border: Color(0xFF262C38),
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

/// Restrained crimson-and-neutral mobile theme for Kala.
class AppTheme {
  const AppTheme._();

  static const Color _lightPrimary = Color(0xFFB91C1C);
  static const Color _darkPrimary = Color(0xFFEF4444);

  static ThemeData get light {
    const scheme = ColorScheme.light(
      primary: _lightPrimary,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFFEE2E2),
      onPrimaryContainer: Color(0xFF7F1D1D),
      secondary: Color(0xFF334155),
      onSecondary: Colors.white,
      surface: Color(0xFFF8F9FA),
      onSurface: Color(0xFF0F172A),
      onSurfaceVariant: Color(0xFF475569),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Color(0xFFF1F5F9),
      outline: Color(0xFFCBD5E1),
      outlineVariant: Color(0xFFE2E8F0),
      error: Color(0xFFDC2626),
    );
    return _buildTheme(scheme, KalaSemanticColors.light);
  }

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: _darkPrimary,
      onPrimary: Color(0xFF1E0808),
      primaryContainer: Color(0xFF451215),
      onPrimaryContainer: Color(0xFFFECACA),
      secondary: Color(0xFF94A3B8),
      onSecondary: Color(0xFF0F172A),
      surface: Color(0xFF0F1115),
      onSurface: Color(0xFFF1F5F9),
      onSurfaceVariant: Color(0xFF94A3B8),
      surfaceContainerLowest: Color(0xFF171A21),
      surfaceContainerLow: Color(0xFF1C2029),
      outline: Color(0xFF334155),
      outlineVariant: Color(0xFF262C38),
      error: Color(0xFFF87171),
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
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: semantics.border),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: semantics.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: semantics.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: semantics.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          side: BorderSide(color: semantics.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: semantics.border),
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
