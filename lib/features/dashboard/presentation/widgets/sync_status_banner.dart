import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme.dart';

/// Soft tonal banner displayed when the latest LMS sync failed.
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
        : 'Sinkronisasi gagal.';

    final lower = message.toLowerCase();
    final needsRelogin = lower.contains('token') ||
        lower.contains('login') ||
        lower.contains('401') ||
        lower.contains('403') ||
        lower.contains('sso');

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = context.kalaColors;

    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 4, 20, 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.criticalSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: colors.critical.withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                Icons.sync_problem_rounded,
                color: colors.critical,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonal(
                        onPressed: onRetrySync,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          shape: const StadiumBorder(),
                          backgroundColor: scheme.surfaceContainerLowest,
                          foregroundColor: colors.critical,
                        ),
                        child: const Text('Coba lagi'),
                      ),
                      if (needsRelogin)
                        FilledButton(
                          onPressed: onReloginSso,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            shape: const StadiumBorder(),
                            backgroundColor: colors.critical,
                            foregroundColor: scheme.onPrimary,
                          ),
                          child: const Text('Login ulang'),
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
