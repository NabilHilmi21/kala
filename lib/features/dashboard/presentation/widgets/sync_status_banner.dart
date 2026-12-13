import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme.dart';

/// Non-intrusive banner displayed when the latest LMS sync failed.
class SyncStatusBanner extends StatelessWidget {
  const SyncStatusBanner({
    super.key,
    required this.lastLog,
    required this.onReloginSso,
    required this.onRetrySync,
  });

  final SyncLog? lastLog;
  final VoidCallback onReloginSso;
  final VoidCallback onRetrySync;

  @override
  Widget build(BuildContext context) {
    final log = lastLog;
    if (log == null || log.status != 'FAILED') {
      return const SizedBox.shrink();
    }

    final rawMessage = log.errorMessage?.trim();
    final message = (rawMessage != null && rawMessage.isNotEmpty)
        ? rawMessage
        : 'Sinkronisasi gagal';

    final lower = message.toLowerCase();
    final needsRelogin = lower.contains('token') ||
        lower.contains('login') ||
        lower.contains('401') ||
        lower.contains('403') ||
        lower.contains('sso');

    final theme = Theme.of(context);
    final colors = context.kalaColors;

    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.criticalSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.critical.withValues(alpha: 0.45)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                Icons.sync_problem_outlined,
                color: colors.critical,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton(
                        onPressed: onRetrySync,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          side: BorderSide(
                            color: colors.critical.withValues(alpha: 0.5),
                          ),
                          foregroundColor: colors.critical,
                        ),
                        child: const Text('Coba Lagi'),
                      ),
                      if (needsRelogin)
                        FilledButton(
                          onPressed: onReloginSso,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            backgroundColor: colors.critical,
                            foregroundColor: theme.colorScheme.onPrimary,
                          ),
                          child: const Text('Login ulang SSO'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
