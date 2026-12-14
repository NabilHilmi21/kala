import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/lms_data_source.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/wave_pattern.dart';
import '../../../../core/utils/countdown_formatter.dart';
import 'widgets/dashboard_filter_bar.dart';
import 'widgets/sync_status_banner.dart';
import 'widgets/task_card.dart';

/// Main dashboard displaying urgency-grouped tasks, bottom navigation tabs, and filters.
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
      _showSnackBar('Sinkronisasi gagal');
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

  int _countActive(List<Task> tasks) {
    var count = 0;
    for (final task in tasks) {
      if (task.isCompleted) continue;
      final effective = task.deadline ?? task.localTargetDeadline;
      if (CountdownFormatter.classify(effective, _now) !=
          UrgencyBucket.overdue) {
        count++;
      }
    }
    return count;
  }

  int _countOverdue(List<Task> tasks) {
    var count = 0;
    for (final task in _filterTasks(tasks)) {
      if (task.isCompleted) continue;
      final effective = task.deadline ?? task.localTargetDeadline;
      if (CountdownFormatter.classify(effective, _now) ==
          UrgencyBucket.overdue) {
        count++;
      }
    }
    return count;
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
    final allLoadedTasks = tasksAsync.asData?.value ?? const <Task>[];
    final activeTasksCount = _countActive(allLoadedTasks);
    final overdueCount = _countOverdue(allLoadedTasks);
    final headerSummary = tasksAsync.hasValue
        ? (activeTasksCount > 0 ? '$activeTasksCount tugas aktif' : 'Semua beres')
        : 'Memuat tugas';

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppConstants.appName,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              headerSummary,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: _isSyncing ? null : _runSync,
                  tooltip: _isSyncing ? 'Menyinkronkan' : 'Sinkronkan',
                  style: IconButton.styleFrom(
                    fixedSize: const Size(44, 44),
                    backgroundColor: scheme.surfaceContainerLowest,
                    foregroundColor: scheme.onSurface,
                    disabledBackgroundColor: scheme.surfaceContainerLowest,
                    shape: const CircleBorder(),
                  ),
                  icon: _isSyncing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_rounded, size: 20),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: widget.onOpenSettings,
                  tooltip: 'Pengaturan',
                  style: IconButton.styleFrom(
                    fixedSize: const Size(44, 44),
                    backgroundColor: scheme.surfaceContainerLowest,
                    foregroundColor: scheme.onSurface,
                    shape: const CircleBorder(),
                  ),
                  icon: const Icon(Icons.settings_outlined, size: 20),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.onAddManualTask,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah'),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: scheme.outlineVariant),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedTabIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedTabIndex = index);
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.check_circle_outline_rounded),
              selectedIcon: Icon(Icons.check_circle_rounded),
              label: 'Tugas',
            ),
            NavigationDestination(
              icon: Badge.count(
                count: overdueCount,
                isLabelVisible: overdueCount > 0,
                child: const Icon(Icons.schedule_outlined),
              ),
              selectedIcon: Badge.count(
                count: overdueCount,
                isLabelVisible: overdueCount > 0,
                child: const Icon(Icons.schedule_rounded),
              ),
              label: 'Terlewat',
            ),
            const NavigationDestination(
              icon: Icon(Icons.done_all_rounded),
              selectedIcon: Icon(Icons.done_all_rounded),
              label: 'Selesai',
            ),
          ],
        ),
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
        emptyIcon: Icons.schedule_rounded,
        emptyTitle: 'Tidak ada yang terlewat',
        emptySubtitle: _hasActiveFilter
            ? 'Tidak ada tugas terlewat yang cocok dengan filter'
            : 'Semua tenggat masih aman',
      );
    }
    return _buildFlatTab(
      tasks: completedTasks,
      emptyIcon: Icons.done_all_rounded,
      emptyTitle: 'Belum ada yang selesai',
      emptySubtitle: _hasActiveFilter
          ? 'Tidak ada tugas selesai yang cocok dengan filter'
          : 'Centang tugas yang sudah selesai untuk melihatnya di sini',
    );
  }

  Widget _buildActiveTab(
    List<Task> activeTasks, {
    required bool hasAnyTasks,
  }) {
    if (activeTasks.isEmpty) {
      return _EmptyScrollableState(
        icon: Icons.check_circle_outline_rounded,
        title: 'Belum ada tugas',
        subtitle: _hasActiveFilter
            ? 'Tidak ada tugas yang cocok dengan filter'
            : hasAnyTasks
                ? 'Semua tugas aktif sudah selesai atau terlewat'
                : 'Tarik ke bawah untuk sinkron atau tambah tugas baru',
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

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = context.kalaColors;
    final isDark = theme.brightness == Brightness.dark;

    // Identify the single earliest-deadline task to render as the dark wave hero card.
    final int? featuredTaskId = critical.isNotEmpty
        ? critical.first.id
        : upcoming.isNotEmpty
            ? upcoming.first.id
            : later.isNotEmpty
                ? later.first.id
                : null;

    final groups = <_TaskGroup>[
      if (critical.isNotEmpty)
        _TaskGroup(
          title: 'Kritis',
          badgeBackground: colors.critical,
          badgeForeground: isDark ? const Color(0xFF1A0A0A) : Colors.white,
          tasks: critical,
        ),
      if (upcoming.isNotEmpty)
        _TaskGroup(
          title: 'Mendatang',
          badgeBackground: colors.upcoming,
          badgeForeground: isDark ? const Color(0xFF1A1200) : Colors.white,
          tasks: upcoming,
        ),
      if (later.isNotEmpty)
        _TaskGroup(
          title: 'Nanti',
          badgeBackground: scheme.primary,
          badgeForeground: scheme.onPrimary,
          tasks: later,
        ),
      if (noDueDate.isNotEmpty)
        _TaskGroup(
          title: 'Tanpa tenggat',
          badgeBackground: scheme.surfaceContainerHigh,
          badgeForeground: scheme.onSurfaceVariant,
          tasks: noDueDate,
        ),
    ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
      children: [
        for (var g = 0; g < groups.length; g++) ...[
          if (g > 0) const SizedBox(height: 24),
          _GroupHeader(group: groups[g]),
          const SizedBox(height: 12),
          for (var i = 0; i < groups[g].tasks.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            if (groups[g].tasks[i].id == featuredTaskId)
              _FeaturedTaskCard(
                key: ValueKey('featured_task_card_${groups[g].tasks[i].id}'),
                task: groups[g].tasks[i],
                now: _now,
                onTap: () => widget.onOpenTask(groups[g].tasks[i].id),
                onToggleCompleted: (completed) =>
                    _handleToggleCompleted(groups[g].tasks[i], completed),
              )
            else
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
    required IconData emptyIcon,
    required String emptyTitle,
    String? emptySubtitle,
  }) {
    if (tasks.isEmpty) {
      return _EmptyScrollableState(
        icon: emptyIcon,
        title: emptyTitle,
        subtitle: emptySubtitle,
        onResetFilters: _hasActiveFilter ? _resetFilters : null,
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
      itemCount: tasks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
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
    required this.badgeBackground,
    required this.badgeForeground,
    required this.tasks,
  });

  final String title;
  final Color badgeBackground;
  final Color badgeForeground;
  final List<Task> tasks;
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.group});

  final _TaskGroup group;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      header: true,
      child: Row(
        children: [
          Text(
            group.title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            constraints: const BoxConstraints(minWidth: 24, minHeight: 22),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: group.badgeBackground,
              shape: const StadiumBorder(),
            ),
            child: Text(
              '${group.tasks.length}',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: group.badgeForeground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturedTaskCard extends StatelessWidget {
  const _FeaturedTaskCard({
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
    final effectiveDeadline = (task.deadline ?? task.localTargetDeadline)!;
    final wib = effectiveDeadline.toUtc().add(const Duration(hours: 7));
    final dateText = DateFormat('d MMM').format(wib);
    final timeText = DateFormat('HH:mm').format(wib);
    final countdownText = CountdownFormatter.formatRemaining(
      effectiveDeadline,
      now,
    );

    final courseName = task.courseName.trim();
    final moduleLabel = AppConstants.moduleTypeLabel(task.moduleType);
    final eyebrow = courseName.isNotEmpty ? courseName : moduleLabel;

    return GestureDetector(
      onTap: onTap,
      child: KalaWaveBackground(
        color: colors.darkSurface,
        borderRadius: BorderRadius.circular(26),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    eyebrow,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.white70,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  label: task.isCompleted
                      ? 'Tandai belum selesai: ${task.title}'
                      : 'Tandai selesai: ${task.title}',
                  checked: task.isCompleted,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      shape: BoxShape.circle,
                    ),
                    child: Checkbox(
                      value: task.isCompleted,
                      onChanged: (_) => onToggleCompleted(!task.isCompleted),
                      activeColor: scheme.primary,
                      checkColor: scheme.onPrimary,
                      side: const BorderSide(
                        color: Colors.white60,
                        width: 1.6,
                      ),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    dateText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.6,
                      height: 1.1,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  timeText,
                  style: AppTheme.tabularCountdownStyle(
                    (theme.textTheme.headlineSmall ?? const TextStyle())
                        .copyWith(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.4,
                      height: 1.1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              task.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                height: 1.3,
              ),
            ),
            if (courseName.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                moduleLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  color: Colors.white60,
                ),
              ),
            ],
            const SizedBox(height: 18),
            Material(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          countdownText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.tabularCountdownStyle(
                            (theme.textTheme.labelLarge ?? const TextStyle())
                                .copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: scheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onPrimary,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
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
    final scheme = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          icon,
                          size: 28,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          subtitle!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (onResetFilters != null) ...[
                        const SizedBox(height: 20),
                        FilledButton.tonal(
                          onPressed: onResetFilters,
                          child: const Text('Reset filter'),
                        ),
                      ],
                    ],
                  ),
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
    final scheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 28,
                  color: scheme.error,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Gagal memuat tugas',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: onRetry,
                child: const Text('Muat ulang'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
