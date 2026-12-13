import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/lms_data_source.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/countdown_formatter.dart';
import 'widgets/dashboard_filter_bar.dart';
import 'widgets/sync_status_banner.dart';
import 'widgets/task_card.dart';

/// Main dashboard displaying urgency-grouped tasks, overdue/completed tabs, and filters.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({
    super.key,
    required this.onOpenTask,
    required this.onAddManualTask,
    required this.onOpenSettings,
    required this.onReloginSso,
  });

  final ValueChanged<int> onOpenTask;
  final VoidCallback onAddManualTask;
  final VoidCallback onOpenSettings;
  final VoidCallback onReloginSso;

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Timer? _ticker;
  late DateTime _now;
  int _selectedTabIndex = 0;
  int? _selectedCourseId;
  String? _selectedModuleType;
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _runSync() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      final count = await ref.read(syncRepositoryProvider).syncNow();
      if (!mounted) return;
      _showSnackBar('Sinkronisasi selesai. $count aktivitas diperbarui.');
    } on LmsAuthException catch (e) {
      if (!mounted) return;
      _showSnackBar(
        e.message,
        action: SnackBarAction(
          label: 'Login ulang',
          onPressed: widget.onReloginSso,
        ),
      );
    } on LmsSyncException catch (e) {
      if (!mounted) return;
      _showSnackBar(e.message);
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Sinkronisasi gagal.');
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _handleToggleCompleted(Task task, bool completed) async {
    await _applyCompletionState(task.id, completed);
    if (!mounted) return;
    _showSnackBar(
      completed ? 'Tugas ditandai selesai.' : 'Tugas dibuka kembali.',
      action: SnackBarAction(
        label: 'Urungkan',
        onPressed: () {
          if (!mounted) return;
          unawaited(_applyCompletionState(task.id, !completed));
        },
      ),
    );
  }

  Future<void> _applyCompletionState(int taskId, bool completed) async {
    final db = ref.read(appDatabaseProvider);
    final notificationService = ref.read(notificationServiceProvider);
    await db.taskDao.markCompleted(taskId, completed);
    if (completed) {
      await notificationService.cancelNotificationsForTask(taskId);
    } else {
      final refreshed = await db.taskDao.getTaskById(taskId);
      if (refreshed != null) {
        await notificationService.scheduleNotificationsForTask(
          refreshed,
          now: _now,
        );
      }
    }
  }

  void _showSnackBar(String message, {SnackBarAction? action}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: action,
        ),
      );
  }

  List<Task> _filterTasks(List<Task> tasks) {
    return tasks.where((task) {
      if (_selectedCourseId != null && task.courseId != _selectedCourseId) {
        return false;
      }
      if (_selectedModuleType != null) {
        if (_selectedModuleType == 'h5p') {
          if (task.moduleType != 'h5p' &&
              task.moduleType != 'h5pactivity' &&
              task.moduleType != 'hvp') {
            return false;
          }
        } else if (task.moduleType != _selectedModuleType) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  bool get _hasActiveFilter =>
      _selectedCourseId != null || _selectedModuleType != null;

  void _resetFilters() {
    setState(() {
      _selectedCourseId = null;
      _selectedModuleType = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(visibleTasksProvider);
    final coursesAsync = ref.watch(visibleCoursesProvider);
    final logsAsync = ref.watch(recentSyncLogsProvider);

    final courses = coursesAsync.asData?.value ?? const <Course>[];
    final effectiveCourseId = _selectedCourseId != null &&
            courses.any((c) => c.courseId == _selectedCourseId)
        ? _selectedCourseId
        : null;
    if (_selectedCourseId != null &&
        coursesAsync.hasValue &&
        effectiveCourseId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedCourseId != null) {
          setState(() => _selectedCourseId = null);
        }
      });
    }
    final logs = logsAsync.asData?.value ?? const <SyncLog>[];
    final lastLog = logs.isNotEmpty ? logs.first : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            onPressed: _isSyncing ? null : _runSync,
            tooltip: _isSyncing ? 'Menyinkronkan' : 'Sinkronkan sekarang',
            icon: _isSyncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded),
          ),
          IconButton(
            onPressed: widget.onOpenSettings,
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: widget.onAddManualTask,
        tooltip: 'Tambah tugas manual',
        child: const Icon(Icons.add),
      ),
      body: tasksAsync.when(
        loading: () => Center(
          child: Semantics(
            label: 'Memuat daftar tugas',
            child: const CircularProgressIndicator(),
          ),
        ),
        error: (error, _) => _ErrorBody(
          onRetry: () => ref.invalidate(visibleTasksProvider),
        ),
        data: (allVisibleTasks) {
          final filtered = _filterTasks(allVisibleTasks);
          final activeTasks = <Task>[];
          final overdueTasks = <Task>[];
          final completedTasks = <Task>[];

          for (final task in filtered) {
            if (task.isCompleted) {
              completedTasks.add(task);
              continue;
            }
            final effective = task.deadline ?? task.localTargetDeadline;
            if (CountdownFormatter.classify(effective, _now) ==
                UrgencyBucket.overdue) {
              overdueTasks.add(task);
            } else {
              activeTasks.add(task);
            }
          }

          overdueTasks.sort((a, b) {
            final da = (a.deadline ?? a.localTargetDeadline)!;
            final db = (b.deadline ?? b.localTargetDeadline)!;
            return db.compareTo(da);
          });
          completedTasks.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

          return Column(
            children: [
              SyncStatusBanner(
                lastLog: lastLog,
                onReloginSso: widget.onReloginSso,
                onRetrySync: _runSync,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment<int>(
                        value: 0,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Aktif (${activeTasks.length})'),
                        ),
                      ),
                      ButtonSegment<int>(
                        value: 1,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Terlewat (${overdueTasks.length})'),
                        ),
                      ),
                      ButtonSegment<int>(
                        value: 2,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Selesai (${completedTasks.length})'),
                        ),
                      ),
                    ],
                    selected: {_selectedTabIndex},
                    onSelectionChanged: (selection) {
                      setState(() {
                        _selectedTabIndex = selection.first;
                      });
                    },
                  ),
                ),
              ),
              DashboardFilterBar(
                courses: courses,
                selectedCourseId: _selectedCourseId,
                onCourseSelected: (courseId) {
                  setState(() => _selectedCourseId = courseId);
                },
                selectedModuleType: _selectedModuleType,
                onModuleTypeSelected: (moduleType) {
                  setState(() => _selectedModuleType = moduleType);
                },
              ),
              const SizedBox(height: 8),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _runSync,
                  child: _buildTabContent(
                    activeTasks: activeTasks,
                    overdueTasks: overdueTasks,
                    completedTasks: completedTasks,
                    hasAnyTasks: allVisibleTasks.isNotEmpty,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTabContent({
    required List<Task> activeTasks,
    required List<Task> overdueTasks,
    required List<Task> completedTasks,
    required bool hasAnyTasks,
  }) {
    if (_selectedTabIndex == 0) {
      return _buildActiveTab(activeTasks, hasAnyTasks: hasAnyTasks);
    }
    if (_selectedTabIndex == 1) {
      return _buildFlatTab(
        tasks: overdueTasks,
        emptyTitle: _hasActiveFilter
            ? 'Tidak ada tugas terlewat yang cocok dengan filter.'
            : 'Tidak ada tugas terlewat.',
        emptySubtitle: _hasActiveFilter
            ? null
            : 'Semua tugas dengan tenggat masih terkendali.',
      );
    }
    return _buildFlatTab(
      tasks: completedTasks,
      emptyTitle: _hasActiveFilter
          ? 'Tidak ada tugas selesai yang cocok dengan filter.'
          : 'Belum ada tugas yang selesai.',
      emptySubtitle: _hasActiveFilter
          ? null
          : 'Tandai selesai pada kartu tugas atau melalui CeLOE.',
    );
  }

  Widget _buildActiveTab(
    List<Task> activeTasks, {
    required bool hasAnyTasks,
  }) {
    if (activeTasks.isEmpty) {
      return _EmptyScrollableState(
        icon: Icons.task_alt_outlined,
        title: _hasActiveFilter
            ? 'Tidak ada tugas yang cocok dengan filter.'
            : 'Belum ada tugas aktif.',
        subtitle: _hasActiveFilter
            ? 'Ubah filter mata kuliah atau jenis aktivitas.'
            : hasAnyTasks
                ? 'Semua tugas aktif sudah selesai atau terlewat.'
                : 'Tarik ke bawah untuk sinkronkan dari CeLOE atau tambah tugas manual.',
        onResetFilters: _hasActiveFilter ? _resetFilters : null,
      );
    }

    final critical = <Task>[];
    final upcoming = <Task>[];
    final later = <Task>[];
    final noDueDate = <Task>[];

    for (final task in activeTasks) {
      final effective = task.deadline ?? task.localTargetDeadline;
      switch (CountdownFormatter.classify(effective, _now)) {
        case UrgencyBucket.critical:
          critical.add(task);
        case UrgencyBucket.upcoming:
          upcoming.add(task);
        case UrgencyBucket.later:
          later.add(task);
        case UrgencyBucket.noDueDate:
          noDueDate.add(task);
        case UrgencyBucket.overdue:
          break;
      }
    }

    int compareByDeadline(Task a, Task b) {
      final da = (a.deadline ?? a.localTargetDeadline)!;
      final db = (b.deadline ?? b.localTargetDeadline)!;
      return da.compareTo(db);
    }

    critical.sort(compareByDeadline);
    upcoming.sort(compareByDeadline);
    later.sort(compareByDeadline);
    noDueDate.sort(
      (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    );

    final colors = context.kalaColors;
    final groups = <_TaskGroup>[
      if (critical.isNotEmpty)
        _TaskGroup(
          title: 'Kritis (< 24 jam)',
          accent: colors.critical,
          icon: Icons.priority_high_rounded,
          tasks: critical,
        ),
      if (upcoming.isNotEmpty)
        _TaskGroup(
          title: 'Mendatang (1 sampai 3 hari)',
          accent: colors.upcoming,
          icon: Icons.schedule_rounded,
          tasks: upcoming,
        ),
      if (later.isNotEmpty)
        _TaskGroup(
          title: 'Nanti (> 3 hari)',
          accent: colors.later,
          icon: Icons.event_available_outlined,
          tasks: later,
        ),
      if (noDueDate.isNotEmpty)
        _TaskGroup(
          title: 'Tanpa Tenggat',
          accent: colors.noDueDate,
          icon: Icons.event_busy_outlined,
          tasks: noDueDate,
        ),
    ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
      children: [
        for (var g = 0; g < groups.length; g++) ...[
          if (g > 0) const SizedBox(height: 16),
          _GroupHeader(group: groups[g]),
          const SizedBox(height: 8),
          for (var i = 0; i < groups[g].tasks.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            TaskCard(
              key: ValueKey('task_card_${groups[g].tasks[i].id}'),
              task: groups[g].tasks[i],
              now: _now,
              onTap: () => widget.onOpenTask(groups[g].tasks[i].id),
              onToggleCompleted: (completed) =>
                  _handleToggleCompleted(groups[g].tasks[i], completed),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildFlatTab({
    required List<Task> tasks,
    required String emptyTitle,
    String? emptySubtitle,
  }) {
    if (tasks.isEmpty) {
      return _EmptyScrollableState(
        icon: Icons.inbox_outlined,
        title: emptyTitle,
        subtitle: emptySubtitle,
        onResetFilters: _hasActiveFilter ? _resetFilters : null,
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
      itemCount: tasks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final task = tasks[index];
        return TaskCard(
          key: ValueKey('task_card_${task.id}'),
          task: task,
          now: _now,
          onTap: () => widget.onOpenTask(task.id),
          onToggleCompleted: (completed) =>
              _handleToggleCompleted(task, completed),
        );
      },
    );
  }
}

class _TaskGroup {
  const _TaskGroup({
    required this.title,
    required this.accent,
    required this.icon,
    required this.tasks,
  });

  final String title;
  final Color accent;
  final IconData icon;
  final List<Task> tasks;
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.group});

  final _TaskGroup group;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Row(
        children: [
          Icon(group.icon, size: 16, color: group.accent),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              group.title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${group.tasks.length}',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyScrollableState extends StatelessWidget {
  const _EmptyScrollableState({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onResetFilters,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onResetFilters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 40,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        subtitle!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (onResetFilters != null) ...[
                      const SizedBox(height: 14),
                      OutlinedButton(
                        onPressed: onResetFilters,
                        child: const Text('Reset Filter'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 40,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              'Gagal memuat daftar tugas.',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Muat Ulang'),
            ),
          ],
        ),
      ),
    );
  }
}
