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
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(
                    Icons.schedule_rounded,
                    color: scheme.onPrimaryContainer,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                AppConstants.appName,
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tugas dan kuis CeLOE di satu tempat.',
                style: textTheme.bodyLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              if (!_isConnected) ...[
                const SizedBox(height: 40),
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
                    _isSyncingSso
                        ? 'Menyinkronkan...'
                        : 'Masuk dengan SSO CeLOE',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: _isSyncingSso ? null : _openTokenSheet,
                  child: const Text('Masuk dengan Token atau QR'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _isSyncingSso ? null : _openIcalSheet,
                  child: const Text('Gunakan kalender (.ics)'),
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
                      borderRadius: BorderRadius.circular(20),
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
              ] else ...[
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: kalaColors.successSurface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: kalaColors.success,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _connectionSummary ?? 'CeLOE terhubung.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Izin pengingat',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _PermissionRow(
                          icon: Icons.notifications_outlined,
                          label: 'Notifikasi',
                          status: _notificationStatus,
                        ),
                        const SizedBox(height: 16),
                        _PermissionRow(
                          icon: Icons.alarm_outlined,
                          label: 'Alarm tepat waktu',
                          status: _exactAlarmStatus,
                        ),
                        const SizedBox(height: 16),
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
                FilledButton.tonalIcon(
                  onPressed: _isRequestingPermissions
                      ? null
                      : _requestPermissions,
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
            ],
          ),
        ),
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

    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: isGranted ? kalaColors.success : scheme.onSurfaceVariant,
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
                color: isGranted ? kalaColors.success : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
