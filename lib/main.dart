import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'core/providers/app_providers.dart';
import 'core/services/secure_storage_service.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/moodle_auth_parser.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/manual_task/presentation/manual_task_form_screen.dart';
import 'features/onboarding/presentation/celoe_sso_webview_screen.dart';
import 'features/onboarding/presentation/ical_setup_sheet.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/task_detail/presentation/task_detail_screen.dart';

final GlobalKey<NavigatorState> kalaNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz_data.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

  final container = ProviderContainer();
  await Future.wait([
    container.read(notificationServiceProvider).initialize(
      onOpenTask: (taskId) {
        kalaNavigatorKey.currentState?.push(
          MaterialPageRoute<void>(
            builder: (_) => TaskDetailScreen(taskId: taskId),
          ),
        );
      },
    ),
    container.read(backgroundSyncServiceProvider).initialize(),
  ]);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const KalaApp(),
    ),
  );
}

/// Root mobile application widget for Kala.
class KalaApp extends ConsumerWidget {
  const KalaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboardedAsync = ref.watch(onboardingCompletedProvider);

    return MaterialApp(
      title: 'Kala',
      navigatorKey: kalaNavigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: onboardedAsync.when(
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        error: (err, stack) => OnboardingScreen(
          onCompleted: () => ref.invalidate(onboardingCompletedProvider),
        ),
        data: (isOnboarded) {
          if (!isOnboarded) {
            return OnboardingScreen(
              onCompleted: () => ref.invalidate(onboardingCompletedProvider),
            );
          }
          return Builder(
            builder: (navContext) => DashboardScreen(
              onOpenTask: (taskId) {
                Navigator.of(navContext).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TaskDetailScreen(taskId: taskId),
                  ),
                );
              },
              onAddManualTask: () {
                Navigator.of(navContext).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ManualTaskFormScreen(),
                  ),
                );
              },
              onOpenSettings: () {
                Navigator.of(navContext).push(
                  MaterialPageRoute<void>(
                    builder: (settingsContext) => SettingsScreen(
                      onReconnectSso: () => _reconnectSso(settingsContext, ref),
                      onSwitchToIcal: () => _switchToIcal(settingsContext, ref),
                      onSignedOut: () {
                        Navigator.of(settingsContext)
                            .popUntil((route) => route.isFirst);
                      },
                    ),
                  ),
                );
              },
              onReloginSso: () => _reconnectSso(navContext, ref),
            ),
          );
        },
      ),
    );
  }

  Future<void> _reconnectSso(BuildContext context, WidgetRef ref) async {
    final bundle = await Navigator.of(context).push<MoodleTokenBundle>(
      MaterialPageRoute<MoodleTokenBundle>(
        builder: (_) => const CeloeSsoWebViewScreen(),
      ),
    );
    if (bundle == null || !context.mounted) return;

    final storage = ref.read(secureStorageProvider);
    await storage.setWsToken(bundle.wsToken);
    await storage.setPrivateToken(bundle.privateToken);
    await storage.setSiteUrl(MoodleAuthParser.defaultCeloeBaseUrl);
    await storage.setAuthMode(SecureStorageService.authModeApi);
    ref.invalidate(authModeProvider);

    try {
      final count = await ref.read(syncRepositoryProvider).syncNow();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('SSO diperbarui. $count aktivitas disinkronkan.'),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('SSO tersimpan, sinkronisasi ulang gagal.'),
        ),
      );
    }
  }

  Future<void> _switchToIcal(BuildContext context, WidgetRef ref) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const IcalSetupSheet(),
    );
    if (saved == true && context.mounted) {
      ref.invalidate(authModeProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sumber data dialihkan ke Feed iCal.')),
      );
    }
  }
}
