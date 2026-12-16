import 'package:flutter_test/flutter_test.dart';
import 'package:get_the_discipline/core/models/gtd_models.dart';
import 'package:get_the_discipline/core/state/gtd_controller.dart';
import 'package:get_the_discipline/main.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Ilk acilista 4 adimli evrensel kurulum acilir ve atlanabilir', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controller = GtdController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(GtdApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Neyi bırakmak istiyorsun?'), findsOneWidget);

    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();

    expect(find.text('GET THE DISCIPLINE'), findsOneWidget);
    expect(find.text('TEMİZ SÜRE'), findsOneWidget);
    expect(find.text('KRİZ'), findsOneWidget);
    expect(find.text('Rehber'), findsOneWidget);
  });

  test('Coklu sayac, hazir paket, kriz adimi, riskli saat ve JSON yedekleme',
      () async {
    SharedPreferences.setMockInitialValues({});
    final controller = GtdController();
    addTearDown(controller.dispose);

    await controller.init();

    // Multi-addiction tracker
    final addedTracker = controller.addAddiction(
      name: 'Sigara',
      streakStart: DateTime.now().subtract(const Duration(days: 2)),
      dailyMoneyCost: 100,
      dailyMinutesSpent: 30,
    );
    expect(addedTracker, isTrue);
    expect(controller.addictions.length, 2);
    expect(controller.activeAddiction.name, 'Sigara');
    expect(controller.totalSavedMoney, greaterThanOrEqualTo(190));

    // Domain packs deduplication
    final firstAdded = controller.addDomainPack(kDomainPacks.first.domains);
    expect(firstAdded, kDomainPacks.first.domains.length);
    final duplicateAdded = controller.addDomainPack(kDomainPacks.first.domains);
    expect(duplicateAdded, 0);

    // Custom panic actions
    expect(controller.addPanicAction('Soğuk duş al'), isTrue);
    expect(controller.panicActions, contains('Soğuk duş al'));
    expect(controller.removePanicAction('Soğuk duş al'), isTrue);

    // Risky hour insight from relapse history
    expect(controller.riskyHourInsight, isNull);
    controller.recordRelapse(
      trigger: 'Stres',
      intensity: 4,
      note: 'Test kaydi',
    );
    expect(controller.riskyHourInsight, isNotNull);
    expect(controller.riskyHourInsight!.totalRelapses, 1);

    // App PIN & JSON backup/restore
    expect(controller.setAppPin('1234'), isTrue);
    expect(controller.verifyAppPin('1234'), isTrue);
    expect(controller.verifyAppPin('0000'), isFalse);

    final backup = controller.exportBackupJson();
    controller.clearAppPin();
    expect(controller.hasAppPin, isFalse);

    final imported = await controller.importBackupJson(backup);
    expect(imported, isTrue);
    expect(controller.hasAppPin, isTrue);
    expect(controller.addictions.length, 2);

    // Flush any pending fire-and-forget microtasks before teardown.
    await Future<void>.delayed(Duration.zero);
  });
}
