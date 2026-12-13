import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/countdown_formatter.dart';

/// Dense task summary card with urgency accent, grade status, and live countdown.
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

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: urgency.accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _UrgencyPill(
                                  label: urgency.label,
                                  icon: urgency.icon,
                                  foreground: urgency.accent,
                                  background: urgency.surface,
                                ),
                                _NeutralPill(
                                  label: AppConstants.moduleTypeLabel(
                                    task.moduleType,
                                  ),
                                ),
                                if (task.courseName.trim().isNotEmpty)
                                  Text(
                                    task.courseName,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Semantics(
                            label: task.isCompleted
                                ? 'Tandai belum selesai: ${task.title}'
                                : 'Tandai selesai: ${task.title}',
                            checked: task.isCompleted,
                            child: SizedBox(
                              width: 44,
                              height: 36,
                              child: Checkbox(
                                value: task.isCompleted,
                                onChanged: (_) =>
                                    onToggleCompleted(!task.isCompleted),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.padded,
                                activeColor: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: task.isCompleted
                              ? theme.colorScheme.onSurfaceVariant
                              : theme.colorScheme.onSurface,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _GradeBadge(task: task),
                          if (task.lmsStatus == 'locked')
                            _LockBadge(lockReason: task.lockReason),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _CountdownLine(
                        effectiveDeadline: effectiveDeadline,
                        hasPersonalTarget: task.deadline == null &&
                            task.localTargetDeadline != null,
                        isCompleted: task.isCompleted,
                        now: now,
                        accentColor: urgency.accent,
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
        label: 'Selesai',
        icon: Icons.check_circle_outline,
        accent: colors.success,
        surface: colors.successSurface,
      );
    }

    switch (CountdownFormatter.classify(effectiveDeadline, now)) {
      case UrgencyBucket.critical:
        return _UrgencyStyle(
          label: 'Kritis',
          icon: Icons.priority_high_rounded,
          accent: colors.critical,
          surface: colors.criticalSurface,
        );
      case UrgencyBucket.upcoming:
        return _UrgencyStyle(
          label: 'Mendatang',
          icon: Icons.schedule_rounded,
          accent: colors.upcoming,
          surface: colors.upcomingSurface,
        );
      case UrgencyBucket.later:
        return _UrgencyStyle(
          label: 'Nanti',
          icon: Icons.event_available_outlined,
          accent: colors.later,
          surface: colors.laterSurface,
        );
      case UrgencyBucket.noDueDate:
        return _UrgencyStyle(
          label: 'Tanpa Tenggat',
          icon: Icons.event_busy_outlined,
          accent: colors.noDueDate,
          surface: colors.noDueDateSurface,
        );
      case UrgencyBucket.overdue:
        return _UrgencyStyle(
          label: 'Terlewat',
          icon: Icons.warning_amber_rounded,
          accent: colors.critical,
          surface: colors.criticalSurface,
        );
    }
  }
}

class _UrgencyStyle {
  const _UrgencyStyle({
    required this.label,
    required this.icon,
    required this.accent,
    required this.surface,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final Color surface;
}

class _UrgencyPill extends StatelessWidget {
  const _UrgencyPill({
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foreground),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _NeutralPill extends StatelessWidget {
  const _NeutralPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kalaColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: colors.border),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _GradeBadge extends StatelessWidget {
  const _GradeBadge({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kalaColors;

    final String label;
    if (!task.isGraded) {
      label = 'Latihan';
    } else if (task.gradeRaw != null && task.gradeMax != null) {
      label =
          'Nilai ${_formatNumber(task.gradeRaw!)}/${_formatNumber(task.gradeMax!)}';
    } else if (task.gradeRaw != null) {
      label = 'Nilai ${_formatNumber(task.gradeRaw!)}';
    } else if (task.gradeMax != null) {
      label = 'Bernilai • Maks ${_formatNumber(task.gradeMax!)}';
    } else {
      label = 'Bernilai';
    }

    final isGradedStyle = task.isGraded;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isGradedStyle
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.55)
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isGradedStyle
              ? theme.colorScheme.primary.withValues(alpha: 0.25)
              : colors.border,
        ),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: isGradedStyle
              ? theme.colorScheme.onPrimaryContainer
              : theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  static String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(1);
  }
}

class _LockBadge extends StatelessWidget {
  const _LockBadge({required this.lockReason});

  final String? lockReason;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kalaColors;
    final reason = lockReason?.trim();
    final text = (reason != null && reason.isNotEmpty && reason.length <= 44)
        ? 'Terkunci: $reason'
        : 'Terkunci';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.upcomingSurface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: colors.upcoming.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline, size: 12, color: colors.upcoming),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.upcoming,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CountdownLine extends StatelessWidget {
  const _CountdownLine({
    required this.effectiveDeadline,
    required this.hasPersonalTarget,
    required this.isCompleted,
    required this.now,
    required this.accentColor,
  });

  final DateTime? effectiveDeadline;
  final bool hasPersonalTarget;
  final bool isCompleted;
  final DateTime now;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final deadline = effectiveDeadline;
    if (deadline == null) {
      return Row(
        children: [
          Icon(
            Icons.event_busy_outlined,
            size: 15,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Belum ada tenggat dari dosen',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
    }

    final remainingText = CountdownFormatter.formatRemaining(deadline, now);
    final wibText = CountdownFormatter.formatWibDateTime(deadline);
    final dateLabel = hasPersonalTarget ? '$wibText (Target pribadi)' : wibText;

    return Row(
      children: [
        Icon(
          Icons.timer_outlined,
          size: 15,
          color: isCompleted ? theme.colorScheme.onSurfaceVariant : accentColor,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                remainingText,
                style: AppTheme.tabularCountdownStyle(
                  (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
                    color: isCompleted
                        ? theme.colorScheme.onSurfaceVariant
                        : accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                dateLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
