import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/countdown_formatter.dart';
import '../../../core/utils/html_sanitizer.dart';
import '../../manual_task/presentation/manual_task_form_screen.dart';

/// Displays full task metadata, grade/LMS status, local target deadline,
/// per-task reminder controls, and completion actions.
class TaskDetailScreen extends ConsumerStatefulWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final int taskId;

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  Timer? _countdownTimer;
  DateTime _now = DateTime.now();
  bool _isMutating = false;

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _now = DateTime.now();
      });
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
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
      helpText: 'Pilih tanggal target pribadi',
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
            'Tugas "${task.title}" dan seluruh pengingatnya akan dihapus.',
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
          const SnackBar(content: Text('Tautan tidak dapat dibuka.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tautan tidak dapat dibuka.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final taskAsync = ref.watch(taskByIdProvider(widget.taskId));
    final rulesAsync = ref.watch(reminderRulesProvider);

    return taskAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Detail Tugas')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Detail Tugas')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Gagal memuat detail tugas.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
      ),
      data: (task) {
        if (task == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Tugas')),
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
                      'Tugas tidak ditemukan.',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final isManual = task.source == 'MANUAL';
        final validUri = _validHttpsUri(task.activityUrl);
        final plainDescription = HtmlSanitizer.toPlainText(task.description);
        final showStatusCard = !isManual ||
            task.isGraded ||
            task.lmsStatus != null ||
            task.gradeMax != null ||
            task.gradeRaw != null ||
            task.lockReason != null;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Tugas'),
            actions: isManual
                ? [
                    IconButton(
                      tooltip: 'Ubah tugas',
                      icon: const Icon(Icons.edit_outlined),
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
                    IconButton(
                      tooltip: 'Hapus tugas',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: _isMutating
                          ? null
                          : () => _confirmAndDeleteManualTask(task),
                    ),
                  ]
                : null,
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _TaskHeaderCard(task: task, now: _now),
                if (showStatusCard) ...[
                  const SizedBox(height: 12),
                  _GradeStatusCard(task: task),
                ],
                if (plainDescription.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _DescriptionCard(
                    title: isManual ? 'Catatan' : 'Deskripsi',
                    content: plainDescription,
                  ),
                ],
                if (validUri != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _openInCeloe(validUri),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Buka di CeLOE'),
                    ),
                  ),
                ],
                if (task.deadline == null) ...[
                  const SizedBox(height: 12),
                  _TargetDeadlineCard(
                    localTarget: task.localTargetDeadline,
                    isBusy: _isMutating,
                    onPick: () => _pickLocalTargetDeadline(task),
                    onClear: () => _clearLocalTargetDeadline(task),
                  ),
                ],
                const SizedBox(height: 12),
                _ReminderSectionCard(
                  task: task,
                  rulesAsync: rulesAsync,
                  isBusy: _isMutating,
                  onToggleMuted: (muted) => _toggleMuted(task, muted),
                  onAddCustomReminder: () => _showAddCustomReminderDialog(task),
                  onRemoveCustomOffset: (offset) =>
                      _removeCustomOffset(task, offset),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isMutating ? null : () => _toggleCompleted(task),
                    icon: Icon(
                      task.isCompleted
                          ? Icons.replay
                          : Icons.check_circle_outline,
                    ),
                    label: Text(
                      task.isCompleted ? 'Buka Kembali' : 'Tandai Selesai',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TaskHeaderCard extends StatelessWidget {
  const _TaskHeaderCard({required this.task, required this.now});

  final Task task;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.kalaColors;
    final effectiveDeadline = task.deadline ?? task.localTargetDeadline;
    final bucket = CountdownFormatter.classify(effectiveDeadline, now);
    final remainingLabel = CountdownFormatter.formatRemaining(
      effectiveDeadline,
      now,
    );

    final (Color accent, Color surface) = task.isCompleted
        ? (semantics.success, semantics.successSurface)
        : switch (bucket) {
            UrgencyBucket.critical ||
            UrgencyBucket.overdue =>
              (semantics.critical, semantics.criticalSurface),
            UrgencyBucket.upcoming => (
                semantics.upcoming,
                semantics.upcomingSurface,
              ),
            UrgencyBucket.later => (semantics.later, semantics.laterSurface),
            UrgencyBucket.noDueDate => (
                semantics.noDueDate,
                semantics.noDueDateSurface,
              ),
          };

    final isUsingLocalTarget =
        task.deadline == null && task.localTargetDeadline != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    task.courseName,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: semantics.border),
                  ),
                  child: Text(
                    AppConstants.moduleTypeLabel(task.moduleType),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              task.title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                decoration:
                    task.isCompleted ? TextDecoration.lineThrough : null,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: accent.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        task.isCompleted
                            ? Icons.check_circle_outline
                            : Icons.schedule_outlined,
                        size: 18,
                        color: accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          task.isCompleted ? 'Selesai' : remainingLabel,
                          style: AppTheme.tabularCountdownStyle(
                            theme.textTheme.titleSmall?.copyWith(
                                  color: accent,
                                  fontWeight: FontWeight.w700,
                                ) ??
                                TextStyle(
                                  color: accent,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (effectiveDeadline != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      isUsingLocalTarget
                          ? 'Target pribadi: ${CountdownFormatter.formatWibDateTime(effectiveDeadline)}'
                          : CountdownFormatter.formatWibDateTime(
                              effectiveDeadline,
                            ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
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

    final Color statusColor = switch (task.lmsStatus) {
      'submitted' || 'graded' => semantics.success,
      'locked' => semantics.upcoming,
      _ => colors.onSurfaceVariant,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Status dan Nilai LMS',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(statusIcon, size: 18, color: statusColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    statusLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                if (gradeLabel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      gradeLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            if (isLocked || lockReason.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: semantics.upcomingSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: semantics.upcoming.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 18,
                      color: semantics.upcoming,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        lockReason.isNotEmpty
                            ? lockReason
                            : 'Aktivitas masih terkunci oleh prasyarat di CeLOE.',
                        style: theme.textTheme.bodySmall?.copyWith(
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
      return 'Latihan tanpa nilai';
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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SelectionArea(
              child: Text(
                content,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetDeadlineCard extends StatelessWidget {
  const _TargetDeadlineCard({
    required this.localTarget,
    required this.isBusy,
    required this.onPick,
    required this.onClear,
  });

  final DateTime? localTarget;
  final bool isBusy;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Target Tenggat Pribadi',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              localTarget == null
                  ? 'Tugas ini belum punya tenggat dari CeLOE. Pasang target lokal agar pengingat tetap berjalan.'
                  : 'Target tersimpan: ${CountdownFormatter.formatWibDateTime(localTarget!)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isBusy ? null : onPick,
                    icon: const Icon(Icons.event_available_outlined),
                    label: Text(
                      localTarget == null ? 'Atur Target' : 'Ubah Target',
                    ),
                  ),
                ),
                if (localTarget != null) ...[
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: isBusy ? null : onClear,
                    child: const Text('Hapus'),
                  ),
                ],
              ],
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            value: task.isMuted,
            onChanged: isBusy ? null : onToggleMuted,
            title: Text(
              'Bisukan pengingat',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              task.isMuted
                  ? 'Notifikasi untuk tugas ini dinonaktifkan.'
                  : 'Notifikasi mengikuti aturan aktif dan jadwal khusus.',
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aturan pengingat aktif',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                rulesAsync.when(
                  data: (rules) {
                    final enabledRules =
                        rules.where((rule) => rule.isEnabled).toList();
                    if (enabledRules.isEmpty) {
                      return Text(
                        'Belum ada aturan global yang aktif.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      );
                    }
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: enabledRules.map((rule) {
                        return Chip(
                          label: Text(rule.label),
                          visualDensity: VisualDensity.compact,
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                if (customOffsets.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Pengingat khusus tugas ini',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: customOffsets.map((offset) {
                      return InputChip(
                        label: Text(
                          NotificationService.formatOffsetLabel(offset),
                        ),
                        deleteIcon: const Icon(Icons.close, size: 16),
                        deleteButtonTooltipMessage: 'Hapus pengingat',
                        onDeleted: isBusy
                            ? null
                            : () => onRemoveCustomOffset(offset),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: isBusy ? null : onAddCustomReminder,
                    icon: const Icon(Icons.notification_add_outlined),
                    label: const Text('Tambah Pengingat Khusus'),
                  ),
                ),
              ],
            ),
          ),
        ],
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
      title: const Text('Tambah Pengingat Khusus'),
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
                labelText: 'Jumlah waktu sebelum tenggat',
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
            const SizedBox(height: 12),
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
