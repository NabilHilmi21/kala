import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/lms_data_source.dart';
import '../../../core/services/secure_storage_service.dart';
import '../../../core/theme/app_theme.dart';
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
            'Akun CeLOE terhubung. $syncedCount aktivitas ditemukan.';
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
        _connectionSummary = 'Token CeLOE tersimpan.';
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
        _connectionSummary = 'Kalender .ics terhubung.';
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

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                    child: _isConnected
                        ? _buildPermissionsStep(
                            scheme: scheme,
                            kalaColors: kalaColors,
                            textTheme: textTheme,
                          )
                        : _buildConnectStep(
                            scheme: scheme,
                            kalaColors: kalaColors,
                            textTheme: textTheme,
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBrandRow(
    ColorScheme scheme,
    TextTheme textTheme, {
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: scheme.primary,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          AppConstants.appName,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        if (trailing != null) ...[
          const Spacer(),
          trailing,
        ],
      ],
    );
  }

  Widget _buildConnectStep({
    required ColorScheme scheme,
    required KalaSemanticColors kalaColors,
    required TextTheme textTheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildBrandRow(scheme, textTheme),
        const SizedBox(height: 28),
        const _OnboardingPreviewCard(),
        const SizedBox(height: 28),
        Text(
          'Pantau semua tenggat CeLOE.',
          style: textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.18,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Sinkron otomatis. Pengingat tepat waktu.',
          style: textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: kalaColors.criticalSurface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 20,
                  color: kalaColors.critical,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: kalaColors.critical,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        const Spacer(),
        FilledButton.icon(
          onPressed: _isSyncingSso ? null : _startSsoLogin,
          icon: _isSyncingSso
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.login_rounded),
          label: Text(
            _isSyncingSso ? 'Menyinkronkan...' : 'Masuk dengan SSO CeLOE',
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _isSyncingSso ? null : _openTokenSheet,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 13,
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
              child: OutlinedButton(
                onPressed: _isSyncingSso ? null : _openIcalSheet,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 13,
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
        const SizedBox(height: 16),
        Text(
          'Data tersimpan lokal di perangkat Anda.',
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildPermissionsStep({
    required ColorScheme scheme,
    required KalaSemanticColors kalaColors,
    required TextTheme textTheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildBrandRow(
          scheme,
          textTheme,
          trailing: DecoratedBox(
            decoration: ShapeDecoration(
              color: kalaColors.successSurface,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                'Terhubung',
                style: textTheme.labelMedium?.copyWith(
                  color: kalaColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Aktifkan pengingat',
          style: textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.18,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _connectionSummary ?? 'Akun CeLOE terhubung.',
          style: textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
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
          child: _isCompleting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Buka Kala'),
        ),
      ],
    );
  }
}

class _OnboardingPreviewCard extends StatelessWidget {
  const _OnboardingPreviewCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kalaColors = context.kalaColors;

    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PreviewTaskTile(
              title: 'Kuis Struktur Data',
              subtitle: 'IF-46-01',
              badgeLabel: '2 jam lagi',
              badgeBackground: kalaColors.criticalSurface,
              badgeForeground: kalaColors.critical,
            ),
            const SizedBox(height: 10),
            _PreviewTaskTile(
              title: 'Laporan Praktikum 4',
              subtitle: 'Pemrograman Mobile',
              badgeLabel: 'Besok',
              badgeBackground: kalaColors.upcomingSurface,
              badgeForeground: kalaColors.upcoming,
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewTaskTile extends StatelessWidget {
  const _PreviewTaskTile({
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(
            Icons.radio_button_unchecked_rounded,
            size: 20,
            color: scheme.outline,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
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
          const SizedBox(width: 10),
          DecoratedBox(
            decoration: ShapeDecoration(
              color: badgeBackground,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                  : scheme.surfaceContainerHigh,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                isGranted ? 'Aktif' : 'Belum',
                style: textTheme.labelMedium?.copyWith(
                  color: isGranted
                      ? kalaColors.success
                      : scheme.onSurfaceVariant,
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
