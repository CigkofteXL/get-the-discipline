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

  test('Aliskanlik zinciri, aylik isi haritasi ve haftalik 0-100 disiplin skoru',
      () async {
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

  test('Planli Kati Mod zaman araligi, gece yarisi gecisi ve koruma kilidi',
      () async {
    // Same-day window: 19:00 - 21:30 on weekdays (Mon..Fri)
    final study = StrictSchedule(
      id: 's1',
      name: 'Ders Bloğu',
      startHour: 19,
      startMinute: 0,
      endHour: 21,
      endMinute: 30,
      days: [1, 2, 3, 4, 5],
    );
    // 2026-12-14 is Monday
    expect(study.isActiveAt(DateTime(2026, 12, 14, 19, 0)), isTrue);
    expect(study.isActiveAt(DateTime(2026, 12, 14, 21, 29)), isTrue);
    expect(study.isActiveAt(DateTime(2026, 12, 14, 21, 30)), isFalse);
    // 2026-12-19 is Saturday (not in weekdays)
    expect(study.isActiveAt(DateTime(2026, 12, 19, 20, 0)), isFalse);

    // Overnight window: 23:00 - 06:00 on Friday only (day 5)
    final sleep = StrictSchedule(
      id: 's2',
      name: 'Uyku Koruması',
      startHour: 23,
      startMinute: 0,
      endHour: 6,
      endMinute: 0,
      days: [5],
    );
    // Friday 23:15 -> active
    expect(sleep.isActiveAt(DateTime(2026, 12, 18, 23, 15)), isTrue);
    // Saturday 02:30 -> still active from Friday overnight window
    expect(sleep.isActiveAt(DateTime(2026, 12, 19, 2, 30)), isTrue);
    // Saturday 06:00 -> ended
    expect(sleep.isActiveAt(DateTime(2026, 12, 19, 6, 0)), isFalse);

    // Controller add + active tamper lock + backup/restore
    SharedPreferences.setMockInitialValues({});
    final controller = GtdController();
    addTearDown(controller.dispose);
    await controller.init();

    final now = DateTime.now();
    final start = now.subtract(const Duration(minutes: 30));
    final end = now.add(const Duration(minutes: 30));
    final added = await controller.addStrictSchedule(
      name: 'Aktif Test Bloğu',
      startHour: start.hour,
      startMinute: start.minute,
      endHour: end.hour,
      endMinute: end.minute,
      days: const [1, 2, 3, 4, 5, 6, 7],
    );
    expect(added, isTrue);
    expect(controller.strictSchedules.length, 1);
    expect(controller.isScheduledStrictActive, isTrue);

    final activeId = controller.strictSchedules.first.id;
    // Cannot disable or delete an actively running schedule
    expect(await controller.toggleStrictSchedule(activeId, false), isFalse);
    expect(await controller.deleteStrictSchedule(activeId), isFalse);

    // JSON backup preserves strictSchedules
    final backup = controller.exportBackupJson();
    final restored = GtdController();
    addTearDown(restored.dispose);
    await restored.init();
    expect(await restored.importBackupJson(backup), isTrue);
    expect(restored.strictSchedules.length, 1);
    expect(restored.strictSchedules.first.name, 'Aktif Test Bloğu');

    await Future<void>.delayed(Duration.zero);
  });
}
