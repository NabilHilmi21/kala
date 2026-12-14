import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/countdown_formatter.dart';

/// Clean Google Tasks-inspired task card with circular completion toggle and countdown pill.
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
    final colors = context.kalaColors;
    final effectiveDeadline = task.deadline ?? task.localTargetDeadline;
    final urgency = _resolveUrgency(colors, effectiveDeadline);

    final courseName = task.courseName.trim();
    final moduleLabel = AppConstants.moduleTypeLabel(task.moduleType);
    final subtitle =
        courseName.isNotEmpty ? '$courseName · $moduleLabel' : moduleLabel;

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

    final scheme = theme.colorScheme;

    return Card(
      color: scheme.surfaceContainerLowest,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 14, 16, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
              const SizedBox(width: 4),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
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
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _CountdownPill(
                            label: countdownLabel,
                            icon: urgency.icon,
                            foreground: urgency.accent,
                            background: urgency.surface,
                          ),
                          if (task.gradeRaw != null)
                            _SecondaryPill(
                              label: _formatGradeLabel(
                                task.gradeRaw!,
                                task.gradeMax,
                              ),
                              foreground: scheme.onSecondaryContainer,
                              background: scheme.secondaryContainer,
                            )
                          else if (task.lmsStatus == 'locked')
                            _SecondaryPill(
                              label: 'Terkunci',
                              icon: Icons.lock_outline_rounded,
                              foreground: colors.upcoming,
                              background: colors.upcomingSurface,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _UrgencyStyle _resolveUrgency(
    KalaSemanticColors colors,
    DateTime? effectiveDeadline,
  ) {
    if (task.isCompleted) {
      return _UrgencyStyle(
        icon: Icons.check_circle_rounded,
        accent: colors.success,
        surface: colors.successSurface,
      );
    }

    switch (CountdownFormatter.classify(effectiveDeadline, now)) {
      case UrgencyBucket.critical:
        return _UrgencyStyle(
          icon: Icons.timer_outlined,
          accent: colors.critical,
          surface: colors.criticalSurface,
        );
      case UrgencyBucket.upcoming:
        return _UrgencyStyle(
          icon: Icons.schedule_rounded,
          accent: colors.upcoming,
          surface: colors.upcomingSurface,
        );
      case UrgencyBucket.later:
        return _UrgencyStyle(
          icon: Icons.event_available_rounded,
          accent: colors.later,
          surface: colors.laterSurface,
        );
      case UrgencyBucket.noDueDate:
        return _UrgencyStyle(
          icon: Icons.event_busy_rounded,
          accent: colors.noDueDate,
          surface: colors.noDueDateSurface,
        );
      case UrgencyBucket.overdue:
        return _UrgencyStyle(
          icon: Icons.warning_amber_rounded,
          accent: colors.critical,
          surface: colors.criticalSurface,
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

class _UrgencyStyle {
  const _UrgencyStyle({
    required this.icon,
    required this.accent,
    required this.surface,
  });

  final IconData icon;
  final Color accent;
  final Color surface;
}

class _CountdownPill extends StatelessWidget {
  const _CountdownPill({
    required this.label,
    required this.icon,
    required this.foreground,
    required this.background,
  });

  final String label;
  final IconData icon;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTheme.tabularCountdownStyle(
              (theme.textTheme.labelMedium ?? const TextStyle()).copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SecondaryPill extends StatelessWidget {
  const _SecondaryPill({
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
