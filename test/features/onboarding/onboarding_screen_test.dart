import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kala/core/providers/app_providers.dart';
import 'package:kala/core/services/background_sync_service.dart';
import 'package:kala/core/services/ical_data_source.dart';
import 'package:kala/core/services/lms_data_source.dart';
import 'package:kala/core/services/moodle_api_service.dart';
import 'package:kala/core/services/secure_storage_service.dart';
import 'package:kala/core/services/sync_repository.dart';
import 'package:kala/core/theme/app_theme.dart';
import 'package:kala/core/utils/moodle_auth_parser.dart';
import 'package:kala/features/onboarding/presentation/ical_setup_sheet.dart';
import 'package:kala/features/onboarding/presentation/onboarding_screen.dart';
import 'package:kala/features/onboarding/presentation/token_setup_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class MockSecureStorageService extends Mock implements SecureStorageService {}

class MockMoodleApiService extends Mock implements MoodleApiService {}

class MockIcalDataSource extends Mock implements IcalDataSource {}

class MockSyncRepository extends Mock implements SyncRepository {}

class MockBackgroundSyncService extends Mock implements BackgroundSyncService {}

void main() {
  late MockSecureStorageService storage;
  late MockMoodleApiService moodleApi;
  late MockIcalDataSource icalSource;
  late MockSyncRepository syncRepo;
  late MockBackgroundSyncService backgroundSync;

  setUp(() {
    storage = MockSecureStorageService();
    moodleApi = MockMoodleApiService();
    icalSource = MockIcalDataSource();
    syncRepo = MockSyncRepository();
    backgroundSync = MockBackgroundSyncService();

    when(() => storage.getOnboardingCompleted()).thenAnswer((_) async => false);
    when(() => storage.setOnboardingCompleted(any()))
        .thenAnswer((_) async {});
    when(() => storage.getAuthMode()).thenAnswer((_) async => null);
    when(() => storage.getWsToken()).thenAnswer((_) async => null);
    when(() => storage.getPrivateToken()).thenAnswer((_) async => null);
    when(() => storage.getSiteUrl()).thenAnswer((_) async => null);
    when(() => storage.getIcalUrl()).thenAnswer((_) async => null);
    when(() => storage.setAuthMode(any())).thenAnswer((_) async {});
    when(() => storage.setWsToken(any())).thenAnswer((_) async {});
    when(() => storage.setPrivateToken(any())).thenAnswer((_) async {});
    when(() => storage.setSiteUrl(any())).thenAnswer((_) async {});
    when(() => storage.setIcalUrl(any())).thenAnswer((_) async {});
    when(() => backgroundSync.schedulePeriodicSync(any()))
        .thenAnswer((_) async {});
  });

  Widget buildTestApp({required VoidCallback onCompleted}) {
    return ProviderScope(
      overrides: [
        secureStorageProvider.overrideWithValue(storage),
        moodleApiProvider.overrideWithValue(moodleApi),
        icalDataSourceProvider.overrideWithValue(icalSource),
        syncRepositoryProvider.overrideWithValue(syncRepo),
        backgroundSyncServiceProvider.overrideWithValue(backgroundSync),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: OnboardingScreen(onCompleted: onCompleted),
      ),
    );
  }

  testWidgets('renders all three connection actions on Step 1', (tester) async {
    await tester.pumpWidget(buildTestApp(onCompleted: () {}));
    await tester.pumpAndSettle();

    expect(find.text('Masuk dengan SSO CeLOE'), findsOneWidget);
    expect(find.text('Masuk dengan Token atau QR URL'), findsOneWidget);
    expect(find.text('Gunakan Feed Kalender (.ics)'), findsOneWidget);
    expect(
      find.text(
        'Pantau semua tugas dan kuis bernilai CeLOE tanpa login berulang, bebas materi bacaan.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('opens TokenSetupSheet and validates empty input', (tester) async {
    await tester.pumpWidget(buildTestApp(onCompleted: () {}));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Masuk dengan Token atau QR URL'));
    await tester.pumpAndSettle();

    expect(find.byType(TokenSetupSheet), findsOneWidget);

    await tester.tap(find.text('Simpan dan Sinkronkan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Masukkan wstoken atau tautan QR login CeLOE.'),
      findsOneWidget,
    );
    verifyNever(() => syncRepo.syncNow());
  });

  testWidgets('TokenSetupSheet exchanges qrlogin URL and validates via sync',
      (tester) async {
    const qrUrl =
        'moodlemobile://https://lms.telkomuniversity.ac.id/?qrlogin=secretkey&userid=42';

    when(
      () => moodleApi.exchangeQrLoginToken(
        siteUrl: 'https://lms.telkomuniversity.ac.id',
        qrLoginKey: 'secretkey',
        userId: 42,
      ),
    ).thenAnswer(
      (_) async => const MoodleTokenBundle(
        wsToken: 'ws_tok_123',
        privateToken: 'priv_tok_456',
      ),
    );
    when(() => syncRepo.syncNow()).thenAnswer((_) async => 4);

    await tester.pumpWidget(buildTestApp(onCompleted: () {}));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Masuk dengan Token atau QR URL'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), qrUrl);
    await tester.tap(find.text('Simpan dan Sinkronkan'));
    await tester.pumpAndSettle();

    verify(() => storage.setWsToken('ws_tok_123')).called(1);
    verify(() => storage.setPrivateToken('priv_tok_456')).called(1);
    verify(() => storage.setSiteUrl('https://lms.telkomuniversity.ac.id'))
        .called(1);
    verify(() => storage.setAuthMode(SecureStorageService.authModeApi))
        .called(1);
    verify(() => syncRepo.syncNow()).called(1);

    expect(find.byType(TokenSetupSheet), findsNothing);
    expect(find.text('Aktifkan Izin Notifikasi & Alarm'), findsOneWidget);
    expect(find.text('Lanjut ke Dashboard'), findsOneWidget);
  });

  testWidgets('TokenSetupSheet clears stored token when syncNow throws',
      (tester) async {
    when(() => syncRepo.syncNow()).thenThrow(
      const LmsAuthException('Token tidak valid.', errorCode: 'invalidtoken'),
    );

    await tester.pumpWidget(buildTestApp(onCompleted: () {}));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Masuk dengan Token atau QR URL'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'bad_token_abc');
    await tester.tap(find.text('Simpan dan Sinkronkan'));
    await tester.pumpAndSettle();

    verify(() => storage.setWsToken('bad_token_abc')).called(1);
    verify(() => storage.setWsToken(null)).called(1);
    verify(() => storage.setAuthMode(null)).called(1);
    expect(find.text('Token tidak valid.'), findsOneWidget);
    expect(find.byType(TokenSetupSheet), findsOneWidget);
  });

  testWidgets('opens IcalSetupSheet and validates empty input', (tester) async {
    await tester.pumpWidget(buildTestApp(onCompleted: () {}));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gunakan Feed Kalender (.ics)'));
    await tester.pumpAndSettle();

    expect(find.byType(IcalSetupSheet), findsOneWidget);
    expect(find.textContaining('Custom range'), findsOneWidget);
    expect(
      find.textContaining('tidak mendeteksi tugas tanpa tenggat waktu'),
      findsOneWidget,
    );

    await tester.tap(find.text('Validasi dan Hubungkan'));
    await tester.pumpAndSettle();

    expect(find.text('Masukkan URL kalender .ics CeLOE.'), findsOneWidget);
    verifyNever(() => icalSource.validateFeedUrl(any()));
  });

  testWidgets(
      'executes IcalSetupSheet validation/sync and completes Step 2 onboarding',
      (tester) async {
    const icsUrl =
        'https://lms.telkomuniversity.ac.id/calendar/export_execute.php?userid=1&authtoken=abc&preset_what=all&preset_time=custom';
    var completedCalled = false;

    when(() => icalSource.validateFeedUrl(icsUrl)).thenAnswer((_) async {});
    when(() => syncRepo.syncNow()).thenAnswer((_) async => 3);

    await tester.pumpWidget(
      buildTestApp(onCompleted: () => completedCalled = true),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gunakan Feed Kalender (.ics)'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), icsUrl);
    await tester.tap(find.text('Validasi dan Hubungkan'));
    await tester.pumpAndSettle();

    verify(() => icalSource.validateFeedUrl(icsUrl)).called(1);
    verify(() => storage.setIcalUrl(icsUrl)).called(1);
    verify(() => storage.setAuthMode(SecureStorageService.authModeIcal))
        .called(1);
    verify(() => syncRepo.syncNow()).called(1);

    expect(find.byType(IcalSetupSheet), findsNothing);
    expect(find.text('Aktifkan Izin Notifikasi & Alarm'), findsOneWidget);
    expect(find.text('Lanjut ke Dashboard'), findsOneWidget);

    await tester.tap(find.text('Lanjut ke Dashboard'));
    await tester.pumpAndSettle();

    verify(() => backgroundSync.schedulePeriodicSync(3)).called(1);
    verify(() => storage.setOnboardingCompleted(true)).called(1);
    expect(completedCalled, isTrue);
  });
}
