import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/lms_data_source.dart';
import '../../../core/services/secure_storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/wave_pattern.dart';
import '../../../core/utils/moodle_auth_parser.dart';
import 'celoe_sso_webview_screen.dart';
import 'ical_setup_sheet.dart';
import 'token_setup_sheet.dart';

/// Initial two-step onboarding flow: CeLOE connection and alarm permissions.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onCompleted,
  });

  final VoidCallback onCompleted;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _isConnected = false;
  bool _isSyncingSso = false;
  bool _isRequestingPermissions = false;
  bool _isCompleting = false;
  String? _connectionSummary;
  String? _errorMessage;

  PermissionStatus? _notificationStatus;
  PermissionStatus? _exactAlarmStatus;
  PermissionStatus? _batteryStatus;

  Future<void> _startSsoLogin() async {
    if (_isSyncingSso) return;

    final bundle = await Navigator.of(context).push<MoodleTokenBundle>(
      MaterialPageRoute(
        builder: (_) => const CeloeSsoWebViewScreen(),
      ),
    );
    if (bundle == null || !mounted) return;

    setState(() {
      _isSyncingSso = true;
      _errorMessage = null;
    });

    final storage = ref.read(secureStorageProvider);
    try {
      await storage.setWsToken(bundle.wsToken);
      await storage.setPrivateToken(bundle.privateToken);
      await storage.setSiteUrl(MoodleAuthParser.defaultCeloeBaseUrl);
      await storage.setAuthMode(SecureStorageService.authModeApi);

      final syncedCount = await ref.read(syncRepositoryProvider).syncNow();
      ref.invalidate(authModeProvider);

      if (!mounted) return;
      setState(() {
        _isConnected = true;
        _connectionSummary =
            'Akun CeLOE terhubung, $syncedCount aktivitas ditemukan';
      });
    } on LmsAuthException catch (e) {
      await _clearApiCredentials(storage);
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
      });
    } on LmsSyncException catch (e) {
      await _clearApiCredentials(storage);
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
      });
    } catch (_) {
      await _clearApiCredentials(storage);
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Sinkronisasi gagal. Coba masuk lagi.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSyncingSso = false;
        });
      }
    }
  }

  Future<void> _clearApiCredentials(SecureStorageService storage) async {
    await storage.setWsToken(null);
    await storage.setPrivateToken(null);
    await storage.setAuthMode(null);
  }

  Future<void> _openTokenSheet() async {
    final connected = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const TokenSetupSheet(),
    );
    if (connected == true && mounted) {
      setState(() {
        _isConnected = true;
        _errorMessage = null;
        _connectionSummary = 'Token CeLOE tersimpan';
      });
    }
  }

  Future<void> _openIcalSheet() async {
    final connected = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const IcalSetupSheet(),
    );
    if (connected == true && mounted) {
      setState(() {
        _isConnected = true;
        _errorMessage = null;
        _connectionSummary = 'Kalender .ics terhubung';
      });
    }
  }

  Future<void> _requestPermissions() async {
    if (_isRequestingPermissions) return;
    setState(() {
      _isRequestingPermissions = true;
    });

    try {
      final notif = await Permission.notification.request();
      final alarm = await Permission.scheduleExactAlarm.request();
      final battery = await Permission.ignoreBatteryOptimizations.request();
      if (!mounted) return;
      setState(() {
        _notificationStatus = notif;
        _exactAlarmStatus = alarm;
        _batteryStatus = battery;
      });
    } catch (_) {
      // Ignore unsupported platform or unmocked plugin channel errors.
    } finally {
      if (mounted) {
        setState(() {
          _isRequestingPermissions = false;
        });
      }
    }
  }

  Future<void> _finishOnboarding() async {
    if (_isCompleting) return;
    setState(() {
      _isCompleting = true;
    });

    try {
      await ref
          .read(backgroundSyncServiceProvider)
          .schedulePeriodicSync(SecureStorageService.defaultSyncIntervalHours);
      await ref.read(onboardingCompletedProvider.notifier).setCompleted(true);
      if (mounted) {
        widget.onCompleted();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCompleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kalaColors = context.kalaColors;
    final textTheme = Theme.of(context).textTheme;
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: _isConnected
                      ? _buildPermissionsStep(
                          scheme: scheme,
                          kalaColors: kalaColors,
                          textTheme: textTheme,
                          bottomPadding: bottomPadding,
                        )
                      : _buildConnectStep(
                          scheme: scheme,
                          kalaColors: kalaColors,
                          textTheme: textTheme,
                          bottomPadding: bottomPadding,
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildConnectStep({
    required ColorScheme scheme,
    required KalaSemanticColors kalaColors,
    required TextTheme textTheme,
    required double bottomPadding,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppConstants.appName,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const Spacer(),
                const SizedBox(height: 16),
                const _OnboardingPreviewShowcase(),
                const SizedBox(height: 16),
                const Spacer(),
              ],
            ),
          ),
        ),
        KalaWaveBackground(
          color: kalaColors.darkSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          padding: EdgeInsets.fromLTRB(24, 28, 24, 24 + bottomPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'CeLOE Telkom University',
                style: textTheme.labelMedium?.copyWith(
                  color: Colors.white60,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 10),
              const Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    letterSpacing: -0.6,
                    color: Colors.white,
                  ),
                  children: [
                    TextSpan(text: 'Pantau semua\ntugas CeLOE,\n'),
                    TextSpan(
                      text: 'tepat waktu',
                      style: TextStyle(color: Color(0xFF4285F4)),
                    ),
                  ],
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 20,
                        color: Colors.redAccent,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: textTheme.bodyMedium?.copyWith(
                            color: Colors.redAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _isSyncingSso ? null : _startSsoLogin,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                  backgroundColor: scheme.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      scheme.primary.withValues(alpha: 0.6),
                  disabledForegroundColor: Colors.white70,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_isSyncingSso) ...[
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Text(
                      _isSyncingSso
                          ? 'Menyinkronkan...'
                          : 'Masuk dengan SSO CeLOE',
                    ),
                    if (!_isSyncingSso) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_right_rounded, size: 20),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _isSyncingSso ? null : _openTokenSheet,
                      style: FilledButton.styleFrom(
                        backgroundColor: kalaColors.darkSurfaceMuted,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            kalaColors.darkSurfaceMuted.withValues(alpha: 0.6),
                        disabledForegroundColor: Colors.white54,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      child: const Text(
                        'Token / QR',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _isSyncingSso ? null : _openIcalSheet,
                      style: FilledButton.styleFrom(
                        backgroundColor: kalaColors.darkSurfaceMuted,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            kalaColors.darkSurfaceMuted.withValues(alpha: 0.6),
                        disabledForegroundColor: Colors.white54,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      child: const Text(
                        'Kalender .ics',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPermissionsStep({
    required ColorScheme scheme,
    required KalaSemanticColors kalaColors,
    required TextTheme textTheme,
    required double bottomPadding,
  }) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppConstants.appName,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 20),
          KalaWaveBackground(
            color: kalaColors.darkSurface,
            borderRadius: const BorderRadius.all(Radius.circular(24)),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: kalaColors.success.withValues(alpha: 0.2),
                    shape: const StadiumBorder(),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    child: Text(
                      'Terhubung',
                      style: textTheme.labelMedium?.copyWith(
                        color: const Color(0xFF81C995),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Aktifkan pengingat',
                  style: textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _connectionSummary ?? 'Akun CeLOE terhubung',
                  style: textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PermissionRow(
                    icon: Icons.notifications_outlined,
                    label: 'Notifikasi',
                    status: _notificationStatus,
                  ),
                  const Divider(),
                  _PermissionRow(
                    icon: Icons.alarm_outlined,
                    label: 'Alarm tepat waktu',
                    status: _exactAlarmStatus,
                  ),
                  const Divider(),
                  _PermissionRow(
                    icon: Icons.battery_saver_outlined,
                    label: 'Bebas optimasi baterai',
                    status: _batteryStatus,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Spacer(),
          OutlinedButton.icon(
            onPressed: _isRequestingPermissions ? null : _requestPermissions,
            icon: _isRequestingPermissions
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.notifications_active_outlined),
            label: const Text('Aktifkan izin'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _isCompleting ? null : _finishOnboarding,
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              backgroundColor: scheme.primary,
              foregroundColor: Colors.white,
            ),
            child: _isCompleting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Buka Kala'),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPreviewShowcase extends StatelessWidget {
  const _OnboardingPreviewShowcase();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kalaColors = context.kalaColors;

    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PreviewDeadlineCard(
            title: 'Kuis Struktur Data',
            subtitle: 'Pemrograman Mobile',
            badgeLabel: '2 jam lagi',
            badgeBackground: kalaColors.darkSurface,
            badgeForeground: Colors.white,
          ),
          const SizedBox(height: 12),
          _PreviewDeadlineCard(
            title: 'Laporan Praktikum 4',
            subtitle: 'Basis Data',
            badgeLabel: 'Besok',
            badgeBackground: scheme.primary,
            badgeForeground: Colors.white,
          ),
        ],
      ),
    );
  }
}

class _PreviewDeadlineCard extends StatelessWidget {
  const _PreviewDeadlineCard({
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.badgeBackground,
    required this.badgeForeground,
  });

  final String title;
  final String subtitle;
  final String badgeLabel;
  final Color badgeBackground;
  final Color badgeForeground;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          DecoratedBox(
            decoration: ShapeDecoration(
              color: badgeBackground,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                badgeLabel,
                style: textTheme.labelSmall?.copyWith(
                  color: badgeForeground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.label,
    required this.status,
  });

  final IconData icon;
  final String label;
  final PermissionStatus? status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kalaColors = context.kalaColors;
    final textTheme = Theme.of(context).textTheme;
    final isGranted = status?.isGranted ?? false;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isGranted
                  ? kalaColors.successSurface
                  : scheme.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 18,
              color: isGranted ? kalaColors.success : scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 12),
          DecoratedBox(
            decoration: ShapeDecoration(
              color: isGranted
                  ? kalaColors.successSurface
                  : kalaColors.darkSurface,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                isGranted ? 'Aktif' : 'Belum',
                style: textTheme.labelMedium?.copyWith(
                  color: isGranted ? kalaColors.success : Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
