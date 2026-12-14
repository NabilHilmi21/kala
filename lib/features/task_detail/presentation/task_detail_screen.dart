import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/wave_pattern.dart';
import '../../../core/utils/countdown_formatter.dart';
import '../../manual_task/presentation/manual_task_form_screen.dart';

/// Displays task details, deadline countdown, LMS status, reminders, and actions.
class TaskDetailScreen extends ConsumerStatefulWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final int taskId;

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  Timer? _countdownTimer;
  Duration? _currentTickInterval;
  DateTime? _trackedDeadline;
  bool _trackedCompleted = false;
  final ValueNotifier<DateTime> _nowNotifier = ValueNotifier<DateTime>(
    DateTime.now(),
  );
  bool _isMutating = false;

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _nowNotifier.dispose();
    super.dispose();
  }

  void _cancelCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _currentTickInterval = null;
    _trackedDeadline = null;
    _trackedCompleted = false;
  }

  void _scheduleNextTick(DateTime? effectiveDeadline, bool isCompleted) {
    if (isCompleted || effectiveDeadline == null) {
      _cancelCountdownTimer();
      return;
    }

    final diff = effectiveDeadline
        .toUtc()
        .difference(_nowNotifier.value.toUtc());
    final interval = diff.abs() < const Duration(minutes: 10)
        ? const Duration(seconds: 1)
        : const Duration(seconds: 30);

    if (_countdownTimer != null &&
        _countdownTimer!.isActive &&
        _currentTickInterval == interval &&
        _trackedDeadline == effectiveDeadline &&
        _trackedCompleted == isCompleted) {
      return;
    }

    _countdownTimer?.cancel();
    _currentTickInterval = interval;
    _trackedDeadline = effectiveDeadline;
    _trackedCompleted = isCompleted;
    _countdownTimer = Timer(interval, () {
      if (!mounted) return;
      _countdownTimer = null;
      _currentTickInterval = null;
      _nowNotifier.value = DateTime.now();
      _scheduleNextTick(_trackedDeadline, _trackedCompleted);
    });
  }

  Future<void> _toggleCompleted(Task task) async {
    if (_isMutating) return;
    setState(() => _isMutating = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final notifications = ref.read(notificationServiceProvider);
      final nextCompleted = !task.isCompleted;

      await db.taskDao.markCompleted(task.id, nextCompleted);
      if (nextCompleted) {
        await notifications.cancelNotificationsForTask(task.id);
      } else {
        final updated = await db.taskDao.getTaskById(task.id);
        if (updated != null) {
          await notifications.scheduleNotificationsForTask(updated);
        }
      }
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _toggleMuted(Task task, bool muted) async {
    if (_isMutating) return;
    setState(() => _isMutating = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final notifications = ref.read(notificationServiceProvider);

      await db.taskDao.setMuted(task.id, muted);
      if (muted) {
        await notifications.cancelNotificationsForTask(task.id);
      } else {
        final updated = await db.taskDao.getTaskById(task.id);
        if (updated != null) {
          await notifications.scheduleNotificationsForTask(updated);
        }
      }
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _pickLocalTargetDeadline(Task task) async {
    final currentTarget = task.localTargetDeadline;
    final initialWib = currentTarget != null
        ? currentTarget.toUtc().add(const Duration(hours: 7))
        : DateTime.now().toUtc().add(const Duration(hours: 7, days: 1));

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime(initialWib.year, initialWib.month, initialWib.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Pilih tanggal target',
      cancelText: 'Batal',
      confirmText: 'Lanjut',
    );
    if (pickedDate == null || !mounted) return;

    final initialTime = currentTarget != null
        ? TimeOfDay(hour: initialWib.hour, minute: initialWib.minute)
        : const TimeOfDay(hour: 23, minute: 59);
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: 'Pilih jam target (WIB)',
      cancelText: 'Batal',
      confirmText: 'Simpan',
    );
    if (pickedTime == null || !mounted) return;

    final targetUtc = DateTime.utc(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    ).subtract(const Duration(hours: 7));

    setState(() => _isMutating = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final notifications = ref.read(notificationServiceProvider);
      await db.taskDao.setLocalTargetDeadline(task.id, targetUtc);
      final updated = await db.taskDao.getTaskById(task.id);
      if (updated != null) {
        await notifications.scheduleNotificationsForTask(updated);
      }
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _clearLocalTargetDeadline(Task task) async {
    if (_isMutating) return;
    setState(() => _isMutating = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final notifications = ref.read(notificationServiceProvider);
      await db.taskDao.setLocalTargetDeadline(task.id, null);
      await notifications.cancelNotificationsForTask(task.id);
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _showAddCustomReminderDialog(Task task) async {
    final offsetMinutes = await showDialog<int>(
      context: context,
      builder: (_) => const _AddCustomReminderDialog(),
    );
    if (offsetMinutes == null || !mounted) return;

    final existing = NotificationService.parseCustomOffsets(
      task.customReminderOffsets,
    );
    if (existing.contains(offsetMinutes)) return;

    final nextOffsets = [...existing, offsetMinutes]..sort((a, b) => b - a);
    setState(() => _isMutating = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final notifications = ref.read(notificationServiceProvider);
      await db.taskDao.setCustomReminderOffsets(task.id, nextOffsets);
      final updated = await db.taskDao.getTaskById(task.id);
      if (updated != null) {
        await notifications.scheduleNotificationsForTask(updated);
      }
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _removeCustomOffset(Task task, int offsetMinutes) async {
    if (_isMutating) return;
    final nextOffsets = NotificationService.parseCustomOffsets(
      task.customReminderOffsets,
    ).where((value) => value != offsetMinutes).toList();

    setState(() => _isMutating = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final notifications = ref.read(notificationServiceProvider);
      await db.taskDao.setCustomReminderOffsets(task.id, nextOffsets);
      final updated = await db.taskDao.getTaskById(task.id);
      if (updated != null) {
        await notifications.scheduleNotificationsForTask(updated);
      }
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _confirmAndDeleteManualTask(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colors = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Hapus tugas?'),
          content: Text(
            'Tugas "${task.title}" dan pengingatnya akan dihapus',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isMutating = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final notifications = ref.read(notificationServiceProvider);
      await notifications.cancelNotificationsForTask(task.id);
      await db.taskDao.deleteTask(task.id);
      if (!mounted) return;
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _openInCeloe(Uri uri) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tautan tidak dapat dibuka')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tautan tidak dapat dibuka')),
        );
      }
    }
  }

  AppBar _buildAppBar(BuildContext context, {List<Widget>? actions}) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canPop = Navigator.canPop(context);

    return AppBar(
      centerTitle: true,
      automaticallyImplyLeading: false,
      leadingWidth: canPop ? 60 : null,
      leading: canPop
          ? Padding(
              padding: const EdgeInsets.only(left: 20),
              child: Center(
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: IconButton(
                    tooltip: 'Kembali',
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      backgroundColor: colors.surfaceContainerLowest,
                      foregroundColor: colors.onSurface,
                      shape: const CircleBorder(),
                    ),
                    icon: const Icon(Icons.chevron_left_rounded, size: 24),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ),
            )
          : null,
      title: Text(
        'Detail',
        style: theme.textTheme.titleMedium?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      actions: actions,
    );
  }

  @override
  Widget build(BuildContext context) {
    final taskAsync = ref.watch(taskByIdProvider(widget.taskId));
    final rulesAsync = ref.watch(reminderRulesProvider);

    return taskAsync.when(
      loading: () => Scaffold(
        appBar: _buildAppBar(context),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => Scaffold(
        appBar: _buildAppBar(context),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Gagal memuat detail tugas',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
      ),
      data: (task) {
        if (task == null) {
          _cancelCountdownTimer();
          return Scaffold(
            appBar: _buildAppBar(context),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.assignment_late_outlined,
                      size: 40,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tugas tidak ditemukan',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final effectiveDeadline = task.deadline ?? task.localTargetDeadline;
        _scheduleNextTick(effectiveDeadline, task.isCompleted);
        final isManual = task.source == 'MANUAL';
        final validUri = _validHttpsUri(task.activityUrl);
        final plainDescription = (task.description ?? '').trim();
        final showStatusCard = !isManual ||
            task.isGraded ||
            task.lmsStatus != null ||
            task.gradeMax != null ||
            task.gradeRaw != null ||
            task.lockReason != null;
        final colors = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: _buildAppBar(
            context,
            actions: isManual
                ? [
                    Center(
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: IconButton(
                          tooltip: 'Ubah tugas',
                          padding: EdgeInsets.zero,
                          style: IconButton.styleFrom(
                            backgroundColor: colors.surfaceContainerLowest,
                            foregroundColor: colors.onSurface,
                            shape: const CircleBorder(),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: _isMutating
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => ManualTaskFormScreen(
                                        existingTask: task,
                                      ),
                                    ),
                                  );
                                },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: Center(
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: IconButton(
                            tooltip: 'Hapus tugas',
                            padding: EdgeInsets.zero,
                            style: IconButton.styleFrom(
                              backgroundColor: colors.surfaceContainerLowest,
                              foregroundColor: colors.error,
                              shape: const CircleBorder(),
                            ),
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: _isMutating
                                ? null
                                : () => _confirmAndDeleteManualTask(task),
                          ),
                        ),
                      ),
                    ),
                  ]
                : null,
          ),
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                _TaskHeader(task: task),
                const SizedBox(height: 16),
                ValueListenableBuilder<DateTime>(
                  valueListenable: _nowNotifier,
                  builder: (context, now, _) => _CountdownCard(
                    task: task,
                    now: now,
                    isBusy: _isMutating,
                    onPickTarget: () => _pickLocalTargetDeadline(task),
                    onClearTarget: () => _clearLocalTargetDeadline(task),
                  ),
                ),
                if (showStatusCard) ...[
                  const SizedBox(height: 16),
                  _GradeStatusCard(task: task),
                ],
                if (plainDescription.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _DescriptionCard(
                    title: 'Catatan',
                    content: plainDescription,
                  ),
                ],
                const SizedBox(height: 16),
                _ReminderSectionCard(
                  task: task,
                  rulesAsync: rulesAsync,
                  isBusy: _isMutating,
                  onToggleMuted: (muted) => _toggleMuted(task, muted),
                  onAddCustomReminder: () => _showAddCustomReminderDialog(task),
                  onRemoveCustomOffset: (offset) =>
                      _removeCustomOffset(task, offset),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _StickyActionBar(
            task: task,
            activityUri: validUri,
            isBusy: _isMutating,
            onToggleCompleted: () => _toggleCompleted(task),
            onOpenInCeloe:
                validUri != null ? () => _openInCeloe(validUri) : null,
          ),
        );
      },
    );
  }
}

class _TaskHeader extends StatelessWidget {
  const _TaskHeader({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                task.courseName,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: ShapeDecoration(
                color: colors.surfaceContainer,
                shape: const StadiumBorder(),
              ),
              child: Text(
                AppConstants.moduleTypeLabel(task.moduleType),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          task.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
          ),
        ),
      ],
    );
  }
}

class _CountdownCard extends StatelessWidget {
  const _CountdownCard({
    required this.task,
    required this.now,
    required this.isBusy,
    required this.onPickTarget,
    required this.onClearTarget,
  });

  final Task task;
  final DateTime now;
  final bool isBusy;
  final VoidCallback onPickTarget;
  final VoidCallback onClearTarget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final kalaColors = context.kalaColors;
    final effectiveDeadline = task.deadline ?? task.localTargetDeadline;
    final bucket = CountdownFormatter.classify(effectiveDeadline, now);
    final remainingLabel = CountdownFormatter.formatRemaining(
      effectiveDeadline,
      now,
    );

    final (
      Color pillForeground,
      Color pillBackground,
      String pillLabel,
      IconData pillIcon,
    ) = task.isCompleted
        ? (
            const Color(0xFF81C995),
            const Color(0xFF188038).withValues(alpha: 0.28),
            'Selesai',
            Icons.check_circle_outline,
          )
        : switch (bucket) {
            UrgencyBucket.overdue => (
                const Color(0xFFFF8A80),
                const Color(0xFFD93025).withValues(alpha: 0.28),
                'Terlewat',
                Icons.warning_amber_rounded,
              ),
            UrgencyBucket.critical => (
                const Color(0xFFFF8A80),
                const Color(0xFFD93025).withValues(alpha: 0.28),
                'Kritis',
                Icons.schedule_outlined,
              ),
            UrgencyBucket.upcoming => (
                const Color(0xFFFFCA6B),
                const Color(0xFFE37400).withValues(alpha: 0.26),
                'Mendatang',
                Icons.schedule_outlined,
              ),
            UrgencyBucket.later => (
                const Color(0xFF8AB4F8),
                const Color(0xFF1A73E8).withValues(alpha: 0.28),
                'Nanti',
                Icons.event_available_outlined,
              ),
            UrgencyBucket.noDueDate => (
                Colors.white70,
                Colors.white.withValues(alpha: 0.12),
                'Tanpa tenggat',
                Icons.event_busy_outlined,
              ),
          };

    final isUsingLocalTarget =
        task.deadline == null && task.localTargetDeadline != null;

    return KalaWaveBackground(
      color: kalaColors.darkSurface,
      borderRadius: BorderRadius.circular(26),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: ShapeDecoration(
              color: pillBackground,
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(pillIcon, size: 15, color: pillForeground),
                const SizedBox(width: 6),
                Text(
                  pillLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: pillForeground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            task.isCompleted ? 'Selesai' : remainingLabel,
            style: AppTheme.tabularCountdownStyle(
              (theme.textTheme.headlineSmall ?? const TextStyle()).copyWith(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: Colors.white,
              ),
            ),
          ),
          if (effectiveDeadline != null) ...[
            const SizedBox(height: 6),
            Text(
              isUsingLocalTarget
                  ? 'Target pribadi, ${CountdownFormatter.formatWibDateTime(effectiveDeadline)}'
                  : CountdownFormatter.formatWibDateTime(effectiveDeadline),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
              ),
            ),
          ],
          if (task.deadline == null) ...[
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: isBusy ? null : onPickTarget,
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: const StadiumBorder(),
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: const Text('Atur target pribadi'),
                ),
                if (task.localTargetDeadline != null)
                  TextButton(
                    onPressed: isBusy ? null : onClearTarget,
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    child: const Text('Hapus target'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _GradeStatusCard extends StatelessWidget {
  const _GradeStatusCard({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.kalaColors;
    final statusLabel = AppConstants.lmsStatusLabel(task.lmsStatus);
    final isLocked = task.lmsStatus == 'locked';
    final gradeLabel = _buildGradeLabel(task);
    final lockReason = task.lockReason?.trim() ?? '';

    final IconData statusIcon = switch (task.lmsStatus) {
      'submitted' => Icons.task_alt,
      'graded' => Icons.grading_outlined,
      'locked' => Icons.lock_outline,
      _ => Icons.pending_actions_outlined,
    };

    final (Color statusColor, Color statusSurface) = switch (task.lmsStatus) {
      'submitted' || 'graded' => (semantics.success, semantics.successSurface),
      'locked' => (semantics.upcoming, semantics.upcomingSurface),
      _ => (colors.onSurfaceVariant, colors.surfaceContainer),
    };

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Nilai',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: statusSurface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(statusIcon, size: 20, color: statusColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    statusLabel,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                if (gradeLabel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: ShapeDecoration(
                      color: task.gradeRaw != null
                          ? semantics.darkSurface
                          : colors.surfaceContainer,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      gradeLabel,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: task.gradeRaw != null
                            ? Colors.white
                            : colors.onSurface,
                      ),
                    ),
                  ),
              ],
            ),
            if (isLocked || lockReason.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: semantics.upcomingSurface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 18,
                      color: semantics.upcoming,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        lockReason.isNotEmpty
                            ? lockReason
                            : 'Terkunci oleh prasyarat di CeLOE',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String? _buildGradeLabel(Task task) {
    final raw = task.gradeRaw;
    final max = task.gradeMax;
    if (raw != null && max != null) {
      return '${_formatNumber(raw)} / ${_formatNumber(max)}';
    }
    if (max != null) {
      return 'Maks ${_formatNumber(max)}';
    }
    if (raw != null) {
      return _formatNumber(raw);
    }
    if (!task.isGraded) {
      return 'Tanpa nilai';
    }
    return null;
  }

  static String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(1);
  }
}

class _DescriptionCard extends StatelessWidget {
  const _DescriptionCard({required this.title, required this.content});

  final String title;
  final String content;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            SelectionArea(
              child: Text(
                content,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderSectionCard extends StatelessWidget {
  const _ReminderSectionCard({
    required this.task,
    required this.rulesAsync,
    required this.isBusy,
    required this.onToggleMuted,
    required this.onAddCustomReminder,
    required this.onRemoveCustomOffset,
  });

  final Task task;
  final AsyncValue<List<ReminderRule>> rulesAsync;
  final bool isBusy;
  final ValueChanged<bool> onToggleMuted;
  final VoidCallback onAddCustomReminder;
  final ValueChanged<int> onRemoveCustomOffset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final customOffsets = NotificationService.parseCustomOffsets(
      task.customReminderOffsets,
    );

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pengingat',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: task.isMuted,
              onChanged: isBusy ? null : onToggleMuted,
              title: Text(
                'Bisukan pengingat',
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 8),
            rulesAsync.when(
              data: (rules) {
                final enabledRules =
                    rules.where((rule) => rule.isEnabled).toList();
                if (enabledRules.isEmpty && customOffsets.isEmpty) {
                  return Text(
                    'Belum ada pengingat aktif',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  );
                }
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final rule in enabledRules)
                      Chip(
                        backgroundColor: colors.surfaceContainer,
                        side: BorderSide.none,
                        label: Text(rule.label),
                      ),
                    for (final offset in customOffsets)
                      InputChip(
                        backgroundColor: colors.secondaryContainer,
                        side: BorderSide.none,
                        label: Text(
                          NotificationService.formatOffsetLabel(offset),
                        ),
                        deleteIcon: const Icon(Icons.close, size: 16),
                        deleteButtonTooltipMessage: 'Hapus pengingat',
                        onDeleted: isBusy
                            ? null
                            : () => onRemoveCustomOffset(offset),
                      ),
                  ],
                );
              },
              loading: () => const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 14),
            FilledButton.tonalIcon(
              onPressed: isBusy ? null : onAddCustomReminder,
              style: FilledButton.styleFrom(
                backgroundColor: colors.primaryContainer,
                foregroundColor: colors.onPrimaryContainer,
                shape: const StadiumBorder(),
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah pengingat'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddCustomReminderDialog extends StatefulWidget {
  const _AddCustomReminderDialog();

  @override
  State<_AddCustomReminderDialog> createState() =>
      _AddCustomReminderDialogState();
}

class _AddCustomReminderDialogState extends State<_AddCustomReminderDialog> {
  final _formKey = GlobalKey<FormState>();
  final _valueController = TextEditingController();
  String _selectedUnit = 'Jam';

  static const List<String> _units = ['Hari', 'Jam', 'Menit'];

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  void _submit() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    final parsed = int.parse(_valueController.text.trim());
    final multiplier = switch (_selectedUnit) {
      'Hari' => 1440,
      'Jam' => 60,
      _ => 1,
    };
    Navigator.of(context).pop(parsed * multiplier);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah pengingat'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _valueController,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Sebelum tenggat',
                hintText: 'Contoh: 2',
              ),
              validator: (value) {
                final parsed = int.tryParse(value?.trim() ?? '');
                if (parsed == null || parsed <= 0) {
                  return 'Masukkan angka lebih dari 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: _units.map((unit) {
                return ChoiceChip(
                  label: Text(unit),
                  selected: _selectedUnit == unit,
                  onSelected: (_) {
                    setState(() => _selectedUnit = unit);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _StickyActionBar extends StatelessWidget {
  const _StickyActionBar({
    required this.task,
    required this.activityUri,
    required this.isBusy,
    required this.onToggleCompleted,
    required this.onOpenInCeloe,
  });

  final Task task;
  final Uri? activityUri;
  final bool isBusy;
  final VoidCallback onToggleCompleted;
  final VoidCallback? onOpenInCeloe;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final completeIcon =
        task.isCompleted ? Icons.replay : Icons.check_circle_outline;
    final completeLabel = task.isCompleted ? 'Buka kembali' : 'Tandai selesai';

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: colors.outlineVariant),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: activityUri != null
              ? Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenInCeloe,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: const Text(
                          'Buka di CeLOE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: isBusy ? null : onToggleCompleted,
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
                          minimumSize: const Size(0, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        icon: Icon(completeIcon, size: 18),
                        label: Text(
                          completeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                )
              : SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: isBusy ? null : onToggleCompleted,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      minimumSize: const Size(0, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    icon: Icon(completeIcon, size: 18),
                    label: Text(completeLabel),
                  ),
                ),
        ),
      ),
    );
  }
}

Uri? _validHttpsUri(String? rawUrl) {
  if (rawUrl == null || rawUrl.trim().isEmpty) return null;
  final uri = Uri.tryParse(rawUrl.trim());
  if (uri == null ||
      uri.scheme.toLowerCase() != 'https' ||
      uri.host.isEmpty) {
    return null;
  }
  return uri;
}
