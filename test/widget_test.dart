import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_the_discipline/core/l10n/app_l10n.dart';
import 'package:get_the_discipline/core/models/gtd_models.dart';
import 'package:get_the_discipline/core/services/native_bridge.dart';
import 'package:get_the_discipline/core/state/gtd_controller.dart';
import 'package:get_the_discipline/main.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFileBackupBridge extends NativeBridge {
  String? savedFileName;
  String? savedContent;
  String? nextOpenContent;
  BackupFileSaveResult saveResult = BackupFileSaveResult.saved;

  @override
  bool get isSupported => true;

  @override
  Future<void> setLanguageCode(String code) async {}

  @override
  Future<void> updateBlockedDomains(List<String> domains) async {}

  @override
  Future<void> syncReminders(List<Map<String, dynamic>> payload) async {}

  @override
  Future<bool> syncStrictSchedules(List<Map<String, dynamic>> payload) async =>
      true;

  @override
  Future<AppVersionInfo> getAppVersion() async =>
      const AppVersionInfo(versionName: '1.5.0', versionCode: 10);

  @override
  Future<VpnStatus> getVpnStatus() async =>
      const VpnStatus(running: false, blockedCount: 0);

  @override
  Future<StrictModeStatus> getStrictModeStatus() async =>
      const StrictModeStatus.initial();

  @override
  Future<bool> isIgnoringBatteryOptimizations() async => false;

  @override
  Future<BackupFileSaveResult> saveBackupFile({
    required String fileName,
    required String content,
  }) async {
    savedFileName = fileName;
    savedContent = content;
    return saveResult;
  }

  @override
  Future<String?> openBackupFile() async => nextOpenContent;
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Ilk acilista 4 adimli evrensel kurulum acilir ve atlanabilir', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('tr', 'TR');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    AppL10n.setLanguageCode('system');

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

  testWidgets('TR / EN dil gecisi arayuzu aninda cevirir ve yedekte korunur', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    AppL10n.setLanguageCode('system');

    SharedPreferences.setMockInitialValues({});
    final controller = GtdController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(GtdApp(controller: controller));
    await tester.pumpAndSettle();

    // Auto-detected English on en_US
    expect(find.text('What do you want to quit?'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    // Tap Skip to enter Home in English
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('CLEAN STREAK'), findsOneWidget);
    expect(find.text('PANIC'), findsOneWidget);
    expect(find.text('Guide'), findsOneWidget);

    // Switch explicitly to Turkish
    controller.setLanguageCode('tr');
    await tester.pumpAndSettle();

    expect(find.text('TEMİZ SÜRE'), findsOneWidget);
    expect(find.text('KRİZ'), findsOneWidget);

    // Verify languageCode persists through JSON backup/restore
    final backup = controller.exportBackupJson();
    controller.setLanguageCode('en');
    await tester.pump();
    expect(controller.languageCode, 'en');

    final restored = await tester.runAsync(
      () => controller.importBackupJson(backup),
    );
    await tester.pump();
    expect(restored, isTrue);
    expect(controller.languageCode, 'tr');
  });

  test('Coklu sayac, hazir paket, kriz adimi, riskli saat ve JSON yedekleme',
      () async {
    AppL10n.setLanguageCode('tr');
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

  test('Aliskanlik zinciri, aylik isi haritasi ve haftalik 0-100 disiplin skoru',
      () async {
    AppL10n.setLanguageCode('tr');
    SharedPreferences.setMockInitialValues({});
    final controller = GtdController();
    addTearDown(controller.dispose);

    await controller.init();

    final firstTask = controller.tasks.first;
    final now = DateTime.now();

    // Mark 3 consecutive days (today, yesterday, 2 days ago)
    controller.setTaskCompletionOnDate(
      firstTask.id,
      now.subtract(const Duration(days: 2)),
      true,
    );
    controller.setTaskCompletionOnDate(
      firstTask.id,
      now.subtract(const Duration(days: 1)),
      true,
    );
    controller.toggleTask(firstTask.id);

    expect(controller.taskStreak(firstTask), 3);
    expect(firstTask.bestStreak, greaterThanOrEqualTo(3));
    expect(controller.longestActiveTaskStreak, 3);

    // Log a focus session and clean days
    controller.setFocusPreset(50);
    controller.completeFocusSession();
    controller.setDayStatus(now, DayStatus.clean);

    final score = controller.weeklyDisciplineScore;
    expect(score.totalScore, greaterThan(0));
    expect(score.totalScore, lessThanOrEqualTo(100));
    expect(score.taskScore, greaterThan(0));
    expect(score.focusScore, greaterThan(0));
    expect(score.cleanScore, greaterThan(0));
    expect(score.focusMinutesLast7Days, greaterThanOrEqualTo(50));

    // Monthly heatmap (5 weeks = 35 cells)
    final heatmap = controller.buildMonthlyHeatmap(weeks: 5);
    expect(heatmap.length, 35);
    final todayCell = heatmap.firstWhere((d) => d.isToday);
    expect(todayCell.completedTasks, greaterThanOrEqualTo(1));
    expect(todayCell.focusMinutes, greaterThanOrEqualTo(50));
    expect(todayCell.level, greaterThanOrEqualTo(1));

    // Verify JSON backup preserves completedDays & dailyFocusMinutes
    final backup = controller.exportBackupJson();
    final restoredController = GtdController();
    addTearDown(restoredController.dispose);
    await restoredController.init();
    expect(await restoredController.importBackupJson(backup), isTrue);
    expect(restoredController.longestActiveTaskStreak, 3);
    expect(
      restoredController.weeklyDisciplineScore.focusMinutesLast7Days,
      greaterThanOrEqualTo(50),
    );

    await Future<void>.delayed(Duration.zero);
  });

  test('Planli Kati Mod zaman araligi, gece gecisi ve aktif kilit korumasi',
      () async {
    AppL10n.setLanguageCode('tr');
    // Daytime schedule: Mon-Fri 19:00 - 21:30
    final study = StrictSchedule(
      id: 'study',
      label: 'Ders Bloğu',
      startHour: 19,
      startMinute: 0,
      endHour: 21,
      endMinute: 30,
      days: [1, 2, 3, 4, 5],
    );
    // Monday 20:00 -> active
    expect(study.isActiveAt(DateTime(2026, 12, 21, 20, 0)), isTrue);
    // Monday 21:30 -> ended
    expect(study.isActiveAt(DateTime(2026, 12, 21, 21, 30)), isFalse);
    // Saturday 20:00 -> inactive (weekday mismatch)
    expect(study.isActiveAt(DateTime(2026, 12, 19, 20, 0)), isFalse);

    // Overnight schedule: Friday 23:00 - 06:00 (active Saturday 02:30 too)
    final sleep = StrictSchedule(
      id: 'sleep',
      label: 'Gece Uykusu',
      startHour: 23,
      startMinute: 0,
      endHour: 6,
      endMinute: 0,
      days: [5],
    );
    expect(sleep.isActiveAt(DateTime(2026, 12, 18, 23, 15)), isTrue); // Fri
    expect(sleep.isActiveAt(DateTime(2026, 12, 19, 2, 30)), isTrue); // Sat AM
    expect(sleep.isActiveAt(DateTime(2026, 12, 19, 6, 0)), isFalse); // Sat 06:00

    // Controller integration & active-window tamper guard
    SharedPreferences.setMockInitialValues({});
    final controller = GtdController();
    addTearDown(controller.dispose);
    await controller.init();

    final now = DateTime.now();
    // Create a 24h schedule active right now (start == end)
    final added = await controller.addStrictSchedule(
      label: 'Anlık Test Kilidi',
      startHour: now.hour,
      startMinute: now.minute,
      endHour: now.hour,
      endMinute: now.minute,
      days: [1, 2, 3, 4, 5, 6, 7],
    );
    expect(added, isTrue);
    expect(controller.isScheduledStrictActive, isTrue);
    expect(controller.isStrictModeLocked, isTrue);

    // Cannot turn off or delete while active
    final id = controller.strictSchedules.first.id;
    expect(await controller.toggleStrictSchedule(id, false), isFalse);
    expect(await controller.deleteStrictSchedule(id), isFalse);

    // JSON backup/restore preserves strictSchedules
    final backup = controller.exportBackupJson();
    final restored = GtdController();
    addTearDown(restored.dispose);
    await restored.init();
    expect(await restored.importBackupJson(backup), isTrue);
    expect(restored.strictSchedules.length, 1);
    expect(restored.strictSchedules.first.label, 'Anlık Test Kilidi');

    await Future<void>.delayed(Duration.zero);
  });

  test('Dosyadan .json yedekleme ve geri yukleme akisi', () async {
    AppL10n.setLanguageCode('tr');
    SharedPreferences.setMockInitialValues({});
    final bridge = _FakeFileBackupBridge();
    final controller = GtdController(nativeBridge: bridge);
    addTearDown(controller.dispose);

    await controller.init();
    controller.addAddiction(name: 'Oyun');

    final saveStatus = await controller.exportBackupToFile();
    expect(saveStatus, BackupFileSaveResult.saved);
    expect(bridge.savedFileName, startsWith('gtd-backup-'));
    expect(bridge.savedFileName, endsWith('.json'));
    expect(bridge.savedContent, isNotNull);

    // Cancelled picker returns cancelled
    bridge.nextOpenContent = null;
    expect(
      await controller.importBackupFromFile(),
      BackupFileImportStatus.cancelled,
    );

    // Invalid file returns invalidFormat
    bridge.nextOpenContent = 'not valid json';
    expect(
      await controller.importBackupFromFile(),
      BackupFileImportStatus.invalidFormat,
    );

    // Valid exported file restores counters into a fresh controller
    SharedPreferences.setMockInitialValues({});
    final restoredController = GtdController(nativeBridge: bridge);
    addTearDown(restoredController.dispose);
    await restoredController.init();
    expect(restoredController.addictions.length, 1);

    bridge.nextOpenContent = bridge.savedContent;
    expect(
      await restoredController.importBackupFromFile(),
      BackupFileImportStatus.restored,
    );
    expect(restoredController.addictions.length, 2);
    expect(restoredController.activeAddiction.name, 'Oyun');

    await Future<void>.delayed(Duration.zero);
  });
}
