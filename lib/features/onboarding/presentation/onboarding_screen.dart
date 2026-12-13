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
            'Akun CeLOE terhubung. $syncedCount aktivitas bernilai ditemukan.';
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
        _errorMessage = 'Sinkronisasi awal gagal. Silakan coba masuk kembali.';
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
        _connectionSummary = 'Token CeLOE tervalidasi dan siap digunakan.';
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
        _connectionSummary = 'Feed kalender .ics CeLOE berhasil dihubungkan.';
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.schedule,
                      color: scheme.onPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    AppConstants.appName,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Pantau semua tugas dan kuis bernilai CeLOE tanpa login berulang, bebas materi bacaan.',
                style: textTheme.bodyLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              if (!_isConnected) ...[
                _StepHeader(
                  stepLabel: 'Langkah 1 dari 2',
                  title: 'Hubungkan akun CeLOE',
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Masuk satu kali dengan akun SSO Telkom University agar Kala dapat mengambil tenggat tugas, kuis, dan item Gradebook langsung di perangkat Anda.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _isSyncingSso ? null : _startSsoLogin,
                          icon: _isSyncingSso
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.login),
                          label: Text(
                            _isSyncingSso
                                ? 'Menyinkronkan CeLOE...'
                                : 'Masuk dengan SSO CeLOE',
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: _isSyncingSso ? null : _openTokenSheet,
                          child: const Text('Masuk dengan Token atau QR URL'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _isSyncingSso ? null : _openIcalSheet,
                          child: const Text('Gunakan Feed Kalender (.ics)'),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: kalaColors.criticalSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: kalaColors.critical),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 18,
                          color: kalaColors.critical,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: textTheme.bodySmall?.copyWith(
                              color: kalaColors.critical,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: kalaColors.successSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: kalaColors.success),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        color: kalaColors.success,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _connectionSummary ?? 'CeLOE berhasil dihubungkan.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _StepHeader(
                  stepLabel: 'Langkah 2 dari 2',
                  title: 'Izin notifikasi dan alarm',
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Pengingat hitung mundur berjalan di perangkat agar tetap berbunyi saat aplikasi ditutup atau layar mati.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _PermissionRow(
                          icon: Icons.notifications_outlined,
                          label: 'Notifikasi pengingat',
                          status: _notificationStatus,
                        ),
                        const SizedBox(height: 8),
                        _PermissionRow(
                          icon: Icons.alarm_outlined,
                          label: 'Alarm tepat waktu',
                          status: _exactAlarmStatus,
                        ),
                        const SizedBox(height: 8),
                        _PermissionRow(
                          icon: Icons.battery_saver_outlined,
                          label: 'Bebas optimasi baterai',
                          status: _batteryStatus,
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _isRequestingPermissions
                              ? null
                              : _requestPermissions,
                          icon: _isRequestingPermissions
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.security_outlined),
                          label: const Text('Aktifkan Izin Notifikasi & Alarm'),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _isCompleting ? null : _finishOnboarding,
                          child: _isCompleting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Lanjut ke Dashboard'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.stepLabel,
    required this.title,
  });

  final String stepLabel;
  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          stepLabel,
          style: textTheme.labelMedium?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
      ],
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
    final isGranted = status?.isGranted ?? false;
    final statusText = status == null
        ? 'Belum diminta'
        : isGranted
            ? 'Aktif'
            : 'Ditolak';

    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: isGranted ? kalaColors.success : scheme.onSurfaceVariant,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        Text(
          statusText,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: isGranted ? kalaColors.success : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
