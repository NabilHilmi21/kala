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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canPop = Navigator.canPop(context);

    return Scaffold(
      appBar: AppBar(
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
          'Pengaturan',
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          PermissionHealthCard(statusLoader: permissionStatusLoader),
          const SizedBox(height: 24),
          const ReminderRulesSection(),
          const SizedBox(height: 24),
          const _SyncSettingsSection(),
          const SizedBox(height: 24),
          const CourseVisibilitySection(),
          const SizedBox(height: 24),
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
    final colors = theme.colorScheme;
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 10),
          child: Text(
            'Sinkronisasi',
            style: theme.textTheme.titleSmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: selectedInterval,
                  decoration: InputDecoration(
                    labelText: 'Interval sinkronisasi',
                    fillColor: colors.surfaceContainer,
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
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Tampilkan latihan tanpa nilai',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    'Sertakan item di luar gradebook',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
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
                const SizedBox(height: 8),
                const Divider(),
                const SizedBox(height: 14),
                Text(
                  'Riwayat',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                logsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => Text(
                    'Gagal memuat riwayat',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.error,
                    ),
                  ),
                  data: (logs) {
                    if (logs.isEmpty) {
                      return Text(
                        'Belum ada riwayat',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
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
        ),
      ],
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
    final statusSurface =
        isSuccess ? colors.successSurface : colors.criticalSurface;
    final statusIcon =
        isSuccess ? Icons.check_circle_outline : Icons.error_outline;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: statusSurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(statusIcon, size: 18, color: statusColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  CountdownFormatter.formatWibDateTime(log.syncedAt),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${log.tasksFound} tugas',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (log.errorMessage != null && log.errorMessage!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 50),
              child: Text(
                log.errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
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
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Sesi, data tugas, dan jadwal sinkronisasi akan dihapus dari perangkat ini',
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
    final colors = theme.colorScheme;
    final authModeAsync = ref.watch(authModeProvider);

    final (String modeLabel, IconData modeIcon) = authModeAsync.when(
      loading: () => ('Memeriksa', Icons.sync_outlined),
      error: (_, _) => ('Tidak diketahui', Icons.help_outline),
      data: (mode) {
        if (mode == SecureStorageService.authModeIcal) {
          return ('Kalender .ics', Icons.calendar_month_outlined);
        }
        if (mode == SecureStorageService.authModeApi) {
          return ('SSO CeLOE', Icons.verified_user_outlined);
        }
        return ('Belum terhubung', Icons.link_off_outlined);
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 10),
          child: Text(
            'Akun',
            style: theme.textTheme.titleSmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        modeIcon,
                        size: 20,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mode koneksi',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            modeLabel,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onReconnectSso,
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    minimumSize: const Size(0, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.login_outlined),
                  label: const Text('Hubungkan ulang SSO'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: onSwitchToIcal,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: const Text('Gunakan kalender (.ics)'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _confirmSignOut(context, ref),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    foregroundColor: colors.error,
                    side: BorderSide(
                      color: colors.error.withValues(alpha: 0.45),
                    ),
                  ),
                  icon: const Icon(Icons.logout_outlined),
                  label: const Text('Keluar'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
