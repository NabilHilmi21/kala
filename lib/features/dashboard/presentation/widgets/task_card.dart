import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/countdown_formatter.dart';

/// Crisp white task card with circular completion toggle and right-aligned countdown pill.
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.now,
    required this.onTap,
    required this.onToggleCompleted,
  });

  final Task task;
  final DateTime now;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggleCompleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = context.kalaColors;
    final isDark = theme.brightness == Brightness.dark;
    final effectiveDeadline = task.deadline ?? task.localTargetDeadline;
    final pillStyle = _resolvePillStyle(
      scheme: scheme,
      colors: colors,
      effectiveDeadline: effectiveDeadline,
      isDark: isDark,
    );

    final courseName = task.courseName.trim();
    final moduleLabel = AppConstants.moduleTypeLabel(task.moduleType);
    final subtitle = courseName.isNotEmpty ? courseName : moduleLabel;

    final String countdownLabel;
    if (task.isCompleted) {
      countdownLabel = 'Selesai';
    } else if (effectiveDeadline == null) {
      countdownLabel = 'Belum ada tenggat';
    } else {
      countdownLabel = CountdownFormatter.formatRemaining(
        effectiveDeadline,
        now,
      );
    }

    final hasGrade = task.gradeRaw != null;
    final isLocked = !hasGrade && task.lmsStatus == 'locked';

    return Card(
      color: scheme.surfaceContainerLowest,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 14, 16, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Semantics(
                label: task.isCompleted
                    ? 'Tandai belum selesai: ${task.title}'
                    : 'Tandai selesai: ${task.title}',
                checked: task.isCompleted,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Checkbox(
                    value: task.isCompleted,
                    onChanged: (_) => onToggleCompleted(!task.isCompleted),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    activeColor: scheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        height: 1.28,
                        color: task.isCompleted
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                        decoration: task.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (hasGrade) ...[
                      const SizedBox(height: 6),
                      _MetaTag(
                        label: _formatGradeLabel(task.gradeRaw!, task.gradeMax),
                        foreground: scheme.onPrimaryContainer,
                        background: scheme.primaryContainer,
                      ),
                    ] else if (isLocked) ...[
                      const SizedBox(height: 6),
                      _MetaTag(
                        label: 'Terkunci',
                        icon: Icons.lock_outline_rounded,
                        foreground: colors.upcoming,
                        background: colors.upcomingSurface,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _CountdownPill(
                label: countdownLabel,
                foreground: pillStyle.foreground,
                background: pillStyle.background,
              ),
            ],
          ),
        ),
      ),
    );
  }

  _PillStyle _resolvePillStyle({
    required ColorScheme scheme,
    required KalaSemanticColors colors,
    required DateTime? effectiveDeadline,
    required bool isDark,
  }) {
    if (task.isCompleted) {
      return _PillStyle(
        foreground: colors.success,
        background: colors.successSurface,
      );
    }

    switch (CountdownFormatter.classify(effectiveDeadline, now)) {
      case UrgencyBucket.critical:
      case UrgencyBucket.overdue:
        return _PillStyle(
          foreground: isDark ? const Color(0xFF1A0A0A) : Colors.white,
          background: colors.critical,
        );
      case UrgencyBucket.upcoming:
      case UrgencyBucket.later:
        return _PillStyle(
          foreground: Colors.white,
          background: isDark ? colors.darkSurfaceMuted : colors.darkSurface,
        );
      case UrgencyBucket.noDueDate:
        return _PillStyle(
          foreground: colors.noDueDate,
          background: colors.noDueDateSurface,
        );
    }
  }

  static String _formatGradeLabel(double raw, double? max) {
    if (max != null) {
      return 'Nilai ${_formatNumber(raw)}/${_formatNumber(max)}';
    }
    return 'Nilai ${_formatNumber(raw)}';
  }

  static String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(1);
  }
}

class _PillStyle {
  const _PillStyle({
    required this.foreground,
    required this.background,
  });

  final Color foreground;
  final Color background;
}

class _CountdownPill extends StatelessWidget {
  const _CountdownPill({
    required this.label,
    required this.foreground,
    required this.background,
  });

  final String label;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 140),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: ShapeDecoration(
          color: background,
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.tabularCountdownStyle(
            (theme.textTheme.labelMedium ?? const TextStyle()).copyWith(
              fontSize: 12,
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({
    required this.label,
    this.icon,
    required this.foreground,
    required this.background,
  });

  final String label;
  final IconData? icon;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
