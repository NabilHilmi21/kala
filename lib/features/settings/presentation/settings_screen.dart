import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/secure_storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/countdown_formatter.dart';
import 'widgets/course_visibility_section.dart';
import 'widgets/permission_health_card.dart';
import 'widgets/reminder_rules_section.dart';

/// Application settings screen for permissions, reminders, sync, courses, and account.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({
    super.key,
    required this.onReconnectSso,
    required this.onSwitchToIcal,
    required this.onSignedOut,
    this.permissionStatusLoader,
  });

  final VoidCallback onReconnectSso;
  final VoidCallback onSwitchToIcal;
  final VoidCallback onSignedOut;
  final Future<Map<String, bool>> Function()? permissionStatusLoader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          PermissionHealthCard(statusLoader: permissionStatusLoader),
          const SizedBox(height: 16),
          const ReminderRulesSection(),
          const SizedBox(height: 16),
          const _SyncSettingsSection(),
          const SizedBox(height: 16),
          const CourseVisibilitySection(),
          const SizedBox(height: 16),
          _AccountSourceSection(
            onReconnectSso: onReconnectSso,
            onSwitchToIcal: onSwitchToIcal,
            onSignedOut: onSignedOut,
          ),
        ],
      ),
    );
  }
}

class _SyncSettingsSection extends ConsumerWidget {
  const _SyncSettingsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final intervalAsync = ref.watch(syncIntervalProvider);
    final ungradedAsync = ref.watch(includeUngradedPracticeProvider);
    final logsAsync = ref.watch(recentSyncLogsProvider);

    final selectedInterval = intervalAsync.maybeWhen(
      data: (value) => AppConstants.syncIntervalOptions.contains(value)
          ? value
          : SecureStorageService.defaultSyncIntervalHours,
      orElse: () => SecureStorageService.defaultSyncIntervalHours,
    );

    final includeUngraded = ungradedAsync.maybeWhen(
      data: (value) => value,
      orElse: () => false,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sinkronisasi',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: selectedInterval,
              decoration: const InputDecoration(
                labelText: 'Interval Sinkronisasi Latar Belakang',
              ),
              items: [
                for (final hours in AppConstants.syncIntervalOptions)
                  DropdownMenuItem<int>(
                    value: hours,
                    child: Text('Setiap $hours jam'),
                  ),
              ],
              onChanged: intervalAsync.isLoading
                  ? null
                  : (hours) async {
                      if (hours == null) return;
                      await ref
                          .read(syncIntervalProvider.notifier)
                          .setHours(hours);
                    },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tampilkan latihan tanpa nilai'),
              subtitle: const Text(
                'Sertakan tugas dan kuis di luar gradebook.',
              ),
              value: includeUngraded,
              onChanged: ungradedAsync.isLoading
                  ? null
                  : (enabled) async {
                      await ref
                          .read(includeUngradedPracticeProvider.notifier)
                          .setEnabled(enabled);
                    },
            ),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              'Riwayat Sinkronisasi',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            logsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => Text(
                'Gagal memuat riwayat sinkronisasi.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
              data: (logs) {
                if (logs.isEmpty) {
                  return Text(
                    'Belum ada riwayat sinkronisasi.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < logs.length; i++) ...[
                      _SyncLogRow(log: logs[i]),
                      if (i < logs.length - 1) const Divider(),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SyncLogRow extends StatelessWidget {
  const _SyncLogRow({required this.log});

  final SyncLog log;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kalaColors;
    final isSuccess = log.status == 'SUCCESS';
    final statusColor = isSuccess ? colors.success : colors.critical;
    final statusLabel = isSuccess ? 'Berhasil' : 'Gagal';
    final statusIcon =
        isSuccess ? Icons.check_circle_outline : Icons.error_outline;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(statusIcon, size: 16, color: statusColor),
              const SizedBox(width: 6),
              Text(
                statusLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  CountdownFormatter.formatWibDateTime(log.syncedAt),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${log.tasksFound} tugas',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (log.errorMessage != null && log.errorMessage!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              log.errorMessage!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountSourceSection extends ConsumerWidget {
  const _AccountSourceSection({
    required this.onReconnectSso,
    required this.onSwitchToIcal,
    required this.onSignedOut,
  });

  final VoidCallback onReconnectSso;
  final VoidCallback onSwitchToIcal;
  final VoidCallback onSignedOut;

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dan hapus kredensial?'),
        content: const Text(
          'Token sesi, URL feed, dan jadwal sinkronisasi akan dihapus dari perangkat ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await WebViewCookieManager().clearCookies();
    } catch (_) {
      // WebView platform implementation may be absent in unit/widget tests.
    }
    await ref.read(notificationServiceProvider).cancelAllNotifications();
    await ref.read(appDatabaseProvider).clearUserData();
    await ref.read(secureStorageProvider).clearAll();
    await ref.read(backgroundSyncServiceProvider).cancelAll();
    ref.invalidate(authModeProvider);
    ref.invalidate(syncIntervalProvider);
    ref.invalidate(includeUngradedPracticeProvider);
    await ref.read(onboardingCompletedProvider.notifier).setCompleted(false);
    onSignedOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authModeAsync = ref.watch(authModeProvider);

    final modeLabel = authModeAsync.when(
      loading: () => 'Memeriksa...',
      error: (_, _) => 'Tidak diketahui',
      data: (mode) {
        if (mode == SecureStorageService.authModeIcal) {
          return 'Feed Kalender (.ics)';
        }
        if (mode == SecureStorageService.authModeApi) {
          return 'CeLOE API';
        }
        return 'Belum terhubung';
      },
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Akun dan sumber data',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  'Sumber aktif',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    modeLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onReconnectSso,
              icon: const Icon(Icons.login_outlined),
              label: const Text('Login ulang SSO'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onSwitchToIcal,
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('Gunakan Feed Kalender (.ics)'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _confirmSignOut(context, ref),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                side: BorderSide(color: theme.colorScheme.error),
              ),
              icon: const Icon(Icons.logout_outlined),
              label: const Text('Keluar dan hapus kredensial'),
            ),
          ],
        ),
      ),
    );
  }
}
