import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../l10n/app_l10n.dart';
import '../models/gtd_models.dart';
import '../services/native_bridge.dart';
import '../storage/local_storage.dart';

enum BackupFileImportStatus { restored, cancelled, invalidFormat, unsupported }

class GtdController extends ChangeNotifier {
  GtdController({
    LocalStorage? storage,
    NativeBridge? nativeBridge,
  })  : _storage = storage ?? LocalStorage(),
        _native = nativeBridge ?? NativeBridge();

  static const Duration urgeCooldown = Duration(minutes: 15);
  static const int weeklyFocusTargetMinutes = 210;

  final LocalStorage _storage;
  final NativeBridge _native;

  GtdSnapshot _data = GtdSnapshot.initial();
  DateTime _now = DateTime.now();
  Duration _elapsed = Duration.zero;
  int _tickCount = 0;
  Timer? _clockTimer;
  bool _initialized = false;
  bool _disposed = false;

  // Native VPN Blocker status
  bool _vpnRunning = false;
  int _vpnBlockedCount = 0;

  // Native Strict Mode, Battery & App Version status
  StrictModeStatus _strictMode = const StrictModeStatus.initial();
  bool _batteryOptimizationIgnored = false;
  AppVersionInfo _appVersion = const AppVersionInfo(
    versionName: '1.5.0',
    versionCode: 10,
  );

  // Focus Timer (wall-clock based so screen lock doesn't drift)
  int _focusPresetMinutes = 50;
  int _focusSecondsLeft = 50 * 60;
  bool _isFocusRunning = false;
  DateTime? _focusEndTime;
  Timer? _focusTimer;

  bool get initialized => _initialized;
  bool get onboardingCompleted => _data.onboardingCompleted;

  bool get isAndroidNativeSupported => _native.isSupported;
  bool get vpnRunning => _vpnRunning;
  int get vpnBlockedCount => _vpnBlockedCount;
  AppVersionInfo get appVersion => _appVersion;
  String get appVersionLabel => _appVersion.displayLabel;
  StrictModeStatus get strictMode => _strictMode;
  List<StrictSchedule> get strictSchedules =>
      List.unmodifiable(_data.strictSchedules);

  String get languageCode => _data.languageCode;
  bool get isEnglish => AppL10n.isEnglish;

  void setLanguageCode(String code) {
    final normalized = code.trim().toLowerCase();
    final valid =
        (normalized == 'tr' || normalized == 'en' || normalized == 'system')
            ? normalized
            : 'system';
    if (_data.languageCode == valid && AppL10n.languageCode == valid) return;
    _data.languageCode = valid;
    AppL10n.setLanguageCode(valid);
    _persist();
    unawaited(_native.setLanguageCode(valid));
    unawaited(_syncRemindersNative());
    notifyListeners();
  }

  StrictSchedule? get activeStrictSchedule {
    for (final s in _data.strictSchedules) {
      if (s.isActiveAt(_now)) return s;
    }
    return null;
  }

  bool get isScheduledStrictActive =>
      _strictMode.scheduleActive || activeStrictSchedule != null;

  bool get isStrictModeLocked =>
      _strictMode.enabled || isScheduledStrictActive;

  bool get batteryOptimizationIgnored => _batteryOptimizationIgnored;
  List<ReminderConfig> get reminders => List.unmodifiable(_data.reminders);
  List<String> get panicActions => List.unmodifiable(_data.panicActions);

  bool get hasAppPin => _data.appPin.length == 4;
  bool get discreetMode => _data.discreetMode;

  List<AddictionTracker> get addictions => List.unmodifiable(_data.addictions);
  AddictionTracker get activeAddiction => _data.activeAddiction;
  String get activeAddictionId => _data.activeAddiction.id;

  DateTime get streakStart => activeAddiction.streakStart;
  Duration get elapsed => _elapsed;
  Duration get bestStreak => Duration(seconds: activeAddiction.bestStreakSeconds);
  int get disciplineXp => _data.disciplineXp;
  int get urgesConquered => _data.urgesConquered;
  int get focusMinutesToday => _data.focusMinutesToday;
  Map<String, int> get dailyFocusMinutes =>
      Map.unmodifiable(_data.dailyFocusMinutes);
  String get manifesto => _data.manifesto;
  String get localizedManifesto => AppL10n.translateDefaultText(_data.manifesto);
  List<String> get primaryTriggers => List.unmodifiable(_data.primaryTriggers);
  List<String> get reasons => List.unmodifiable(_data.reasons);
  Map<String, DayStatus> get dayLogs => Map.unmodifiable(activeAddiction.dayLogs);
  List<String> get taskCategories => List.unmodifiable(_data.taskCategories);
  List<DisciplineTask> get tasks => List.unmodifiable(_data.tasks);
  List<RelapseEntry> get relapses => List.unmodifiable(activeAddiction.relapses);
  List<String> get blockedDomains => List.unmodifiable(_data.blockedDomains);

  int get focusPresetMinutes => _focusPresetMinutes;
  int get focusSecondsLeft => _focusSecondsLeft;
  bool get isFocusRunning => _isFocusRunning;

  Duration elapsedFor(AddictionTracker tracker) => tracker.elapsedAt(_now);
  double savedMoneyFor(AddictionTracker tracker) => tracker.savedMoneyAt(_now);
  int savedMinutesFor(AddictionTracker tracker) => tracker.savedMinutesAt(_now);

  int taskStreak(DisciplineTask task) => task.currentStreakAt(_now);

  int get longestActiveTaskStreak {
    int best = 0;
    for (final task in _data.tasks) {
      final s = task.currentStreakAt(_now);
      if (s > best) best = s;
    }
    return best;
  }

  int focusMinutesOnDate(DateTime date) {
    final key = GtdSnapshot.dayKeyOf(date);
    final todayKey = GtdSnapshot.dayKeyOf(_now);
    final stored = _data.dailyFocusMinutes[key] ?? 0;
    if (key == todayKey) {
      return stored > _data.focusMinutesToday ? stored : _data.focusMinutesToday;
    }
    return stored;
  }

  WeeklyDisciplineScore get weeklyDisciplineScore {
    final today = DateTime(_now.year, _now.month, _now.day);
    final tasksList = _data.tasks;
    final tracker = activeAddiction;
    final streakStartDay = DateTime(
      tracker.streakStart.year,
      tracker.streakStart.month,
      tracker.streakStart.day,
    );

    int completedTasks = 0;
    final int possibleTasks = tasksList.isEmpty ? 0 : tasksList.length * 7;
    int focusMins = 0;
    int cleanDays = 0;

    for (int i = 0; i < 7; i++) {
      final day = today.subtract(Duration(days: i));
      final key = GtdSnapshot.dayKeyOf(day);

      for (final task in tasksList) {
        if (task.completedDays.contains(key)) {
          completedTasks += 1;
        }
      }

      focusMins += focusMinutesOnDate(day);

      final status = tracker.dayLogs[key];
      if (status == DayStatus.clean || status == DayStatus.tough) {
        cleanDays += 1;
      } else if (status == null) {
        final hasRelapseThatDay = tracker.relapses.any(
          (r) => GtdSnapshot.dayKeyOf(r.date) == key,
        );
        final isWithinActiveStreak = !day.isBefore(streakStartDay) &&
            (i > 0 || tracker.elapsedAt(_now).inHours >= 6);
        if (!hasRelapseThatDay && isWithinActiveStreak) {
          cleanDays += 1;
        }
      }
    }

    final taskScore = possibleTasks <= 0
        ? 0
        : ((completedTasks / possibleTasks) * 45).round().clamp(0, 45);
    final focusScore =
        ((focusMins / weeklyFocusTargetMinutes) * 30).round().clamp(0, 30);
    final cleanScore = ((cleanDays / 7.0) * 25).round().clamp(0, 25);
    final total = (taskScore + focusScore + cleanScore).clamp(0, 100);

    return WeeklyDisciplineScore(
      totalScore: total,
      taskScore: taskScore,
      focusScore: focusScore,
      cleanScore: cleanScore,
      completedTasksLast7Days: completedTasks,
      possibleTasksLast7Days: possibleTasks,
      focusMinutesLast7Days: focusMins,
      cleanDaysLast7Days: cleanDays,
    );
  }

  /// Builds a Mon..Sun aligned grid covering [weeks] weeks ending with the current week.
  List<HeatmapDay> buildMonthlyHeatmap({int weeks = 5}) {
    final safeWeeks = weeks.clamp(1, 12);
    final today = DateTime(_now.year, _now.month, _now.day);
    final todayKey = GtdSnapshot.dayKeyOf(today);
    final daysUntilSunday = DateTime.sunday - today.weekday;
    final gridEnd = today.add(Duration(days: daysUntilSunday));
    final totalDays = safeWeeks * 7;
    final gridStart = gridEnd.subtract(Duration(days: totalDays - 1));
    final totalTasks = _data.tasks.length;

    final result = <HeatmapDay>[];
    for (int i = 0; i < totalDays; i++) {
      final date = gridStart.add(Duration(days: i));
      final key = GtdSnapshot.dayKeyOf(date);
      final isFuture = date.isAfter(today);
      if (isFuture) {
        result.add(
          HeatmapDay(
            date: date,
            dayKey: key,
            completedTasks: 0,
            totalTasks: totalTasks,
            focusMinutes: 0,
            level: 0,
            isToday: false,
            isFuture: true,
          ),
        );
        continue;
      }

      int completed = 0;
      for (final task in _data.tasks) {
        if (task.completedDays.contains(key)) {
          completed += 1;
        }
      }
      final focusMins = focusMinutesOnDate(date);
      final ratio = totalTasks <= 0 ? 0.0 : completed / totalTasks;

      int level = 0;
      if (completed == 0 && focusMins == 0) {
        level = 0;
      } else if (ratio >= 1.0 || (ratio >= 0.67 && focusMins >= 25)) {
        level = 4;
      } else if (ratio >= 0.67 ||
          (ratio >= 0.5 && focusMins >= 25) ||
          focusMins >= 90) {
        level = 3;
      } else if (ratio >= 0.34 || focusMins >= 30) {
        level = 2;
      } else {
        level = 1;
      }

      result.add(
        HeatmapDay(
          date: date,
          dayKey: key,
          completedTasks: completed,
          totalTasks: totalTasks,
          focusMinutes: focusMins,
          level: level,
          isToday: key == todayKey,
          isFuture: false,
        ),
      );
    }
    return result;
  }

  double get totalSavedMoney {
    double sum = 0;
    for (final tracker in _data.addictions) {
      sum += tracker.savedMoneyAt(_now);
    }
    return sum;
  }

  int get totalSavedMinutes {
    int sum = 0;
    for (final tracker in _data.addictions) {
      sum += tracker.savedMinutesAt(_now);
    }
    return sum;
  }

  bool get hasAnySavingsConfig => _data.addictions.any(
        (a) => a.dailyMoneyCost > 0 || a.dailyMinutesSpent > 0,
      );

  RiskyHourInsight? get riskyHourInsight {
    final entries = activeAddiction.relapses;
    if (entries.isEmpty) return null;

    final bucketCounts = List<int>.filled(8, 0); // 8 x 3-hour windows
    for (final entry in entries) {
      final bucket = (entry.date.hour ~/ 3).clamp(0, 7);
      bucketCounts[bucket] += 1;
    }

    int bestBucket = 0;
    int bestCount = 0;
    for (int i = 0; i < bucketCounts.length; i++) {
      if (bucketCounts[i] > bestCount) {
        bestCount = bucketCounts[i];
        bestBucket = i;
      }
    }
    if (bestCount == 0) return null;

    final startHour = bestBucket * 3;
    final endHour = (startHour + 3) % 24;
    final reminderHour = (startHour + 23) % 24; // 30 mins before window start
    const reminderMinute = 30;

    return RiskyHourInsight(
      startHour: startHour,
      endHour: endHour,
      count: bestCount,
      totalRelapses: entries.length,
      recommendedReminderHour: reminderHour,
      recommendedReminderMinute: reminderMinute,
    );
  }

  Duration get urgeCooldownRemaining {
    final last = _data.lastUrgeRecordedAt;
    if (last == null) return Duration.zero;
    final passed = DateTime.now().difference(last);
    if (passed.isNegative) return urgeCooldown;
    final left = urgeCooldown - passed;
    return left.isNegative ? Duration.zero : left;
  }

  bool get canRecordConqueredUrge => urgeCooldownRemaining == Duration.zero;

  String get formattedBestStreak =>
      formatDurationCompact(activeAddiction.bestStreakSeconds);

  bool get isDailyPledgeLocked =>
      _data.pledgeDayKey == GtdSnapshot.dayKeyOf(DateTime.now());

  DayStatus? get todayStatus =>
      activeAddiction.dayLogs[GtdSnapshot.dayKeyOf(DateTime.now())];

  DayStatus? statusForDate(DateTime date) =>
      activeAddiction.dayLogs[GtdSnapshot.dayKeyOf(date)];

  int cleanDaysInMonth(int year, int month) {
    int count = 0;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    for (int d = 1; d <= daysInMonth; d++) {
      final status = statusForDate(DateTime(year, month, d));
      if (status == DayStatus.clean || status == DayStatus.tough) {
        count++;
      }
    }
    return count;
  }

  int totalLoggedCleanDays() {
    return activeAddiction.dayLogs.values
        .where((s) => s == DayStatus.clean || s == DayStatus.tough)
        .length;
  }

  Milestone get currentRank {
    Milestone current = const Milestone(
      days: 0,
      title: 'BAŞLANGIÇ',
      subtitle: 'İlk 24 saati tamamla.',
    );
    for (final m in kMilestones) {
      if (_elapsed.inDays >= m.days) {
        current = m;
      } else {
        break;
      }
    }
    return current;
  }

  Milestone get nextMilestone {
    for (final m in kMilestones) {
      if (_elapsed.inDays < m.days) {
        return m;
      }
    }
    return kMilestones.last;
  }

  double get nextMilestoneProgress {
    final prevDays = currentRank.days;
    final nextDays = nextMilestone.days;
    if (nextDays <= prevDays) return 1.0;
    final totalSeconds = (nextDays - prevDays) * 86400;
    final currentSeconds = _elapsed.inSeconds - (prevDays * 86400);
    return (currentSeconds / totalSeconds).clamp(0.0, 1.0);
  }

  void setOpenPanicHandler(VoidCallback? onOpenPanic) {
    _native.setOpenPanicHandler(onOpenPanic);
  }

  Future<bool> consumePendingPanicLaunch() =>
      _native.consumePendingPanicLaunch();

  Future<bool> requestAddPanicTile() => _native.requestAddPanicTile();

  Future<bool> openVpnSettings() => _native.openVpnSettings();

  Future<bool> openExternalUrl(String url) => _native.openExternalUrl(url);

  bool _syncTodayTaskAndFocusHistory(DateTime now) {
    bool changed = false;
    final todayKey = GtdSnapshot.dayKeyOf(now);
    if (_data.lastActiveDayKey == todayKey) {
      for (final task in _data.tasks) {
        if (task.isDone && !task.completedDays.contains(todayKey)) {
          task.completedDays.add(todayKey);
          final streak = task.currentStreakAt(now);
          if (streak > task.bestStreak) task.bestStreak = streak;
          changed = true;
        }
      }
      if (_data.focusMinutesToday > 0) {
        final stored = _data.dailyFocusMinutes[todayKey] ?? 0;
        if (_data.focusMinutesToday > stored) {
          _data.dailyFocusMinutes[todayKey] = _data.focusMinutesToday;
          changed = true;
        }
      }
    }
    return changed;
  }

  Future<void> init() async {
    _data = await _storage.load();
    if (_disposed) return;
    AppL10n.setLanguageCode(_data.languageCode);
    final now = DateTime.now();
    final autoMarked = _autoMarkCompletedCleanDays(now);
    final historySynced = _syncTodayTaskAndFocusHistory(now);
    _checkDayRollover();
    _syncElapsed(persistIfBest: false);
    if (autoMarked || historySynced) {
      await _persist();
      if (_disposed) return;
    }
    _initialized = true;
    notifyListeners();

    unawaited(_syncNativeOnStart());

    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed) return;
      _tickCount += 1;
      _checkDayRollover();
      _tickStrictCountdown();
      _syncElapsed(persistIfBest: true);
      if (_vpnRunning && _tickCount % 5 == 0) {
        unawaited(refreshVpnStatus());
      }
      if ((_strictMode.enabled || _data.strictSchedules.any((s) => s.enabled)) &&
          _tickCount % 10 == 0) {
        unawaited(refreshStrictModeStatus());
      }
    });
  }

  void _tickStrictCountdown() {
    if (!_strictMode.isUnlockCountdownActive) return;
    final diffMs =
        _strictMode.unlockAtMillis - DateTime.now().millisecondsSinceEpoch;
    final nextSec = diffMs <= 0 ? 0 : (diffMs + 999) ~/ 1000;
    if (nextSec != _strictMode.remainingUnlockSeconds) {
      _strictMode = _strictMode.copyWith(remainingUnlockSeconds: nextSec);
    }
    if (nextSec == 0) {
      unawaited(refreshStrictModeStatus());
    }
  }

  Future<void> _syncNativeOnStart() async {
    if (!_native.isSupported || _disposed) return;
    await _native.setLanguageCode(_data.languageCode);
    if (_disposed) return;
    _appVersion = await _native.getAppVersion();
    if (_disposed) return;
    await _native.updateBlockedDomains(_data.blockedDomains);
    if (_disposed) return;
    await _syncRemindersNative();
    if (_disposed) return;
    await _syncStrictSchedulesNative();
    if (_disposed) return;
    await refreshVpnStatus();
    if (_disposed) return;
    await refreshStrictModeStatus();
    if (_disposed) return;
    await refreshBatteryOptimizationStatus();
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> _syncRemindersNative() async {
    if (!_native.isSupported || _disposed) return;
    await _native.syncReminders(
      _data.reminders.map((r) => r.toLocalizedNativeJson()).toList(),
    );
  }

  Future<bool> _syncStrictSchedulesNative() async {
    if (!_native.isSupported || _disposed) return true;
    return _native.syncStrictSchedules(
      _data.strictSchedules.map((s) => s.toJson()).toList(),
    );
  }

  Future<void> refreshBatteryOptimizationStatus() async {
    if (!_native.isSupported || _disposed) return;
    final ignored = await _native.isIgnoringBatteryOptimizations();
    if (_disposed) return;
    if (ignored != _batteryOptimizationIgnored) {
      _batteryOptimizationIgnored = ignored;
      notifyListeners();
    }
  }

  Future<bool> requestIgnoreBatteryOptimizations() async {
    final opened = await _native.requestIgnoreBatteryOptimizations();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await refreshBatteryOptimizationStatus();
    return opened;
  }

  Future<void> refreshVpnStatus() async {
    if (!_native.isSupported || _disposed) return;
    final status = await _native.getVpnStatus();
    if (_disposed) return;
    if (status.running != _vpnRunning ||
        status.blockedCount != _vpnBlockedCount) {
      _vpnRunning = status.running;
      _vpnBlockedCount = status.blockedCount;
      notifyListeners();
    }
  }

  /// Toggles the local Android DNS-filtering VPN blocker.
  /// Returns the resulting running state.
  Future<bool> toggleVpn() async {
    if (!_native.isSupported) return false;
    if (_vpnRunning) {
      if (isStrictModeLocked) {
        await refreshStrictModeStatus();
        if (isStrictModeLocked) return true;
      }
      final stopped = await _native.stopVpn();
      if (!stopped) {
        await refreshVpnStatus();
        await refreshStrictModeStatus();
        return _vpnRunning;
      }
      _vpnRunning = false;
      notifyListeners();
      return false;
    }
    final started = await _native.startVpn(_data.blockedDomains);
    if (started) {
      _vpnRunning = true;
      notifyListeners();
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await refreshVpnStatus();
    }
    return _vpnRunning;
  }

  // ==================== STRICT MODE ====================
  Future<void> refreshStrictModeStatus() async {
    if (!_native.isSupported || _disposed) return;
    _strictMode = await _native.getStrictModeStatus();
    if (_disposed) return;
    notifyListeners();
  }

  Future<bool> addStrictSchedule({
    required String label,
    required int startHour,
    required int startMinute,
    required int endHour,
    required int endMinute,
    required List<int> days,
  }) async {
    final cleanLabel = label.trim();
    if (cleanLabel.isEmpty) return false;
    final schedule = StrictSchedule(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      label: cleanLabel,
      startHour: startHour.clamp(0, 23),
      startMinute: startMinute.clamp(0, 59),
      endHour: endHour.clamp(0, 23),
      endMinute: endMinute.clamp(0, 59),
      days: days,
      enabled: true,
    );
    _data.strictSchedules.add(schedule);
    _now = DateTime.now();
    await _persist();
    await _syncStrictSchedulesNative();
    await refreshStrictModeStatus();
    notifyListeners();
    return true;
  }

  Future<bool> addPresetStrictSchedule(StrictSchedulePreset preset) async {
    final exists = _data.strictSchedules.any(
      (s) =>
          s.label.toLowerCase() == preset.label.toLowerCase() &&
          s.startHour == preset.startHour &&
          s.startMinute == preset.startMinute &&
          s.endHour == preset.endHour &&
          s.endMinute == preset.endMinute,
    );
    if (exists) return false;
    return addStrictSchedule(
      label: preset.label,
      startHour: preset.startHour,
      startMinute: preset.startMinute,
      endHour: preset.endHour,
      endMinute: preset.endMinute,
      days: preset.days,
    );
  }

  Future<bool> toggleStrictSchedule(String id, bool enabled) async {
    final idx = _data.strictSchedules.indexWhere((s) => s.id == id);
    if (idx == -1) return false;
    final schedule = _data.strictSchedules[idx];
    _now = DateTime.now();

    if (!enabled && (schedule.isActiveAt(_now) || _strictMode.manualEnabled)) {
      return false;
    }

    schedule.enabled = enabled;
    final synced = await _syncStrictSchedulesNative();
    if (!synced) {
      schedule.enabled = !enabled;
      return false;
    }
    await _persist();
    await refreshStrictModeStatus();
    notifyListeners();
    return true;
  }

  Future<bool> deleteStrictSchedule(String id) async {
    final idx = _data.strictSchedules.indexWhere((s) => s.id == id);
    if (idx == -1) return false;
    final schedule = _data.strictSchedules[idx];
    _now = DateTime.now();

    if (schedule.isActiveAt(_now) || _strictMode.manualEnabled) {
      return false;
    }

    _data.strictSchedules.removeAt(idx);
    final synced = await _syncStrictSchedulesNative();
    if (!synced) {
      _data.strictSchedules.insert(idx, schedule);
      return false;
    }
    await _persist();
    await refreshStrictModeStatus();
    notifyListeners();
    return true;
  }

  Future<bool> requestDeviceAdmin() async {
    final ok = await _native.requestDeviceAdmin();
    await refreshStrictModeStatus();
    return ok;
  }

  Future<bool> removeDeviceAdmin() async {
    final ok = await _native.removeDeviceAdmin();
    await refreshStrictModeStatus();
    return ok;
  }

  Future<bool> openDeviceAdminSettings() => _native.openDeviceAdminSettings();

  Future<bool> openAccessibilitySettings() =>
      _native.openAccessibilitySettings();

  Future<bool> openAppDetailsSettings() => _native.openAppDetailsSettings();

  Future<bool> enableStrictMode() async {
    final ok = await _native.enableStrictMode();
    await refreshStrictModeStatus();
    return ok;
  }

  Future<bool> requestStrictUnlock() async {
    final ok = await _native.requestStrictUnlock();
    await refreshStrictModeStatus();
    return ok;
  }

  Future<bool> cancelStrictUnlock() async {
    final ok = await _native.cancelStrictUnlock();
    await refreshStrictModeStatus();
    return ok;
  }

  Future<bool> setStrictCooldown(int minutes) async {
    final ok = await _native.setStrictCooldown(minutes);
    await refreshStrictModeStatus();
    return ok;
  }

  Future<bool> setStrictBlockSettings(bool block) async {
    final ok = await _native.setStrictBlockSettings(block);
    await refreshStrictModeStatus();
    return ok;
  }

  Future<bool> addBlockedPackage(String packageName) async {
    final ok = await _native.addBlockedPackage(packageName);
    await refreshStrictModeStatus();
    return ok;
  }

  Future<bool> removeBlockedPackage(String packageName) async {
    final ok = await _native.removeBlockedPackage(packageName);
    await refreshStrictModeStatus();
    return ok;
  }

  Future<List<InstalledAppInfo>> getInstalledApps() =>
      _native.getInstalledApps();

  // ==================== PRIVACY / PIN ====================
  bool verifyAppPin(String pin) =>
      _data.appPin.length == 4 && _data.appPin == pin.trim();

  bool setAppPin(String pin) {
    final clean = pin.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(clean)) return false;
    _data.appPin = clean;
    _persist();
    notifyListeners();
    return true;
  }

  void clearAppPin() {
    _data.appPin = '';
    _persist();
    notifyListeners();
  }

  void setDiscreetMode(bool value) {
    if (_data.discreetMode == value) return;
    _data.discreetMode = value;
    _persist();
    notifyListeners();
  }

  // ==================== PANIC ACTIONS ====================
  bool addPanicAction(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty || _data.panicActions.contains(clean)) return false;
    _data.panicActions.add(clean);
    _persist();
    notifyListeners();
    return true;
  }

  bool removePanicAction(String action) {
    if (_data.panicActions.length <= 1) return false;
    final removed = _data.panicActions.remove(action);
    if (!removed) return false;
    _persist();
    notifyListeners();
    return true;
  }

  void resetPanicActions() {
    _data.panicActions = List<String>.from(kDefaultPanicActions);
    _persist();
    notifyListeners();
  }

  // ==================== BACKUP / RESTORE (JSON) ====================
  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert(_data.toJson());
  }

  Future<BackupFileSaveResult> exportBackupToFile() async {
    if (!_native.isSupported) return BackupFileSaveResult.unsupported;
    final dateTag = GtdSnapshot.dayKeyOf(DateTime.now());
    final fileName = 'gtd-backup-$dateTag.json';
    return _native.saveBackupFile(
      fileName: fileName,
      content: exportBackupJson(),
    );
  }

  Future<BackupFileImportStatus> importBackupFromFile() async {
    if (!_native.isSupported) return BackupFileImportStatus.unsupported;
    final raw = await _native.openBackupFile();
    if (raw == null) return BackupFileImportStatus.cancelled;
    if (raw.trim().isEmpty) return BackupFileImportStatus.invalidFormat;
    final ok = await importBackupJson(raw);
    return ok
        ? BackupFileImportStatus.restored
        : BackupFileImportStatus.invalidFormat;
  }

  Future<bool> importBackupJson(String raw) async {
    try {
      final decoded = jsonDecode(raw.trim());
      if (decoded is! Map<String, dynamic>) return false;
      final looksValid = decoded.containsKey('addictions') ||
          decoded.containsKey('streakStart') ||
          decoded.containsKey('tasks');
      if (!looksValid) return false;

      final restored = GtdSnapshot.fromJson(decoded);
      restored.onboardingCompleted = true;
      _data = restored;
      AppL10n.setLanguageCode(_data.languageCode);
      _now = DateTime.now();
      _autoMarkCompletedCleanDays(_now);
      _syncTodayTaskAndFocusHistory(_now);
      _elapsed = activeAddiction.elapsedAt(_now);
      _updateAllBestStreaks(_now);
      await _persist();
      if (_disposed) return true;
      await _native.setLanguageCode(_data.languageCode);
      await _native.updateBlockedDomains(_data.blockedDomains);
      await _syncRemindersNative();
      await _syncStrictSchedulesNative();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Returns false if Android denied the notification permission.
  Future<bool> toggleReminder(int id, bool enabled) async {
    final idx = _data.reminders.indexWhere((r) => r.id == id);
    if (idx == -1) return false;
    if (enabled && _native.isSupported) {
      final granted = await _native.requestNotificationPermission();
      if (!granted) return false;
    }
    _data.reminders[idx].enabled = enabled;
    await _persist();
    await _syncRemindersNative();
    notifyListeners();
    return true;
  }

  Future<void> updateReminderTime(int id, int hour, int minute) async {
    final idx = _data.reminders.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    _data.reminders[idx].hour = hour.clamp(0, 23);
    _data.reminders[idx].minute = minute.clamp(0, 59);
    await _persist();
    await _syncRemindersNative();
    notifyListeners();
  }

  Future<bool> applyRiskyHourReminder(int hour, int minute) async {
    if (_native.isSupported) {
      final granted = await _native.requestNotificationPermission();
      if (!granted) return false;
    }
    var idx = _data.reminders.indexWhere((r) => r.id == 1003);
    if (idx == -1) {
      _data.reminders.add(
        ReminderConfig(
          id: 1003,
          label: 'Riskli Saat Uyarısı',
          title: 'Dikkatli saatler',
          body: 'Yalnız kalma, telefonu elinden bırak ve günü temiz kapat.',
          hour: hour.clamp(0, 23),
          minute: minute.clamp(0, 59),
          enabled: true,
        ),
      );
    } else {
      _data.reminders[idx].hour = hour.clamp(0, 23);
      _data.reminders[idx].minute = minute.clamp(0, 59);
      _data.reminders[idx].enabled = true;
    }
    await _persist();
    await _syncRemindersNative();
    notifyListeners();
    return true;
  }

  Future<bool> sendTestNotification() async {
    if (!_native.isSupported) return false;
    final granted = await _native.requestNotificationPermission();
    if (!granted) return false;
    return _native.sendTestNotification(
      title: 'Get The Discipline',
      body: AppL10n.t(
        'Hatırlatıcı bildirimleri sorunsuz çalışıyor.',
        'Reminder notifications are working properly.',
      ),
    );
  }

  bool _autoMarkCompletedCleanDays(DateTime now) {
    bool changed = false;
    final today = DateTime(now.year, now.month, now.day);
    for (final tracker in _data.addictions) {
      if (tracker.elapsedAt(now).inHours < 24) continue;
      final startDay = DateTime(
        tracker.streakStart.year,
        tracker.streakStart.month,
        tracker.streakStart.day,
      );
      final totalDays = today.difference(startDay).inDays.clamp(0, 365);
      for (int i = 0; i < totalDays; i++) {
        final d = startDay.add(Duration(days: i));
        final key = GtdSnapshot.dayKeyOf(d);
        if (!tracker.dayLogs.containsKey(key)) {
          tracker.dayLogs[key] = DayStatus.clean;
          changed = true;
        }
      }
    }
    return changed;
  }

  void _checkDayRollover() {
    final now = DateTime.now();
    final todayKey = GtdSnapshot.dayKeyOf(now);
    bool changed = false;
    if (_data.lastActiveDayKey != todayKey) {
      for (final task in _data.tasks) {
        task.isDone = task.completedDays.contains(todayKey);
      }
      _data.focusMinutesToday = _data.dailyFocusMinutes[todayKey] ?? 0;
      _data.lastActiveDayKey = todayKey;
      for (final tracker in _data.addictions) {
        if (tracker.previousStreakDayKey != todayKey) {
          tracker.previousStreakStart = null;
          tracker.previousStreakDayKey = null;
        }
      }
      changed = true;
    }
    if (_autoMarkCompletedCleanDays(now)) {
      changed = true;
    }
    if (changed) {
      _persist();
    }
  }

  bool _updateAllBestStreaks(DateTime now) {
    bool updatedAny = false;
    for (final tracker in _data.addictions) {
      final secs = tracker.elapsedAt(now).inSeconds;
      if (secs > tracker.bestStreakSeconds) {
        tracker.bestStreakSeconds = secs;
        updatedAny = true;
      }
    }
    return updatedAny;
  }

  void _syncElapsed({required bool persistIfBest}) {
    _now = DateTime.now();
    _elapsed = activeAddiction.elapsedAt(_now);
    final updatedAny = _updateAllBestStreaks(_now);
    if (persistIfBest && updatedAny && _tickCount % 30 == 0) {
      _persist();
    }
    notifyListeners();
  }

  void _backfillCleanDays(AddictionTracker tracker, DateTime now) {
    final startDay = DateTime(
      tracker.streakStart.year,
      tracker.streakStart.month,
      tracker.streakStart.day,
    );
    final today = DateTime(now.year, now.month, now.day);
    final totalDays = today.difference(startDay).inDays.clamp(0, 365);
    for (int i = 0; i < totalDays; i++) {
      final d = startDay.add(Duration(days: i));
      final key = GtdSnapshot.dayKeyOf(d);
      tracker.dayLogs.putIfAbsent(key, () => DayStatus.clean);
    }
  }

  Future<void> _persist() => _storage.save(_data);

  void selectAddiction(String id) {
    if (!_data.addictions.any((a) => a.id == id)) return;
    _data.activeAddictionId = id;
    _now = DateTime.now();
    _elapsed = activeAddiction.elapsedAt(_now);
    _persist();
    notifyListeners();
  }

  bool addAddiction({
    required String name,
    DateTime? streakStart,
    double dailyMoneyCost = 0,
    int dailyMinutesSpent = 0,
  }) {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return false;
    final now = DateTime.now();
    final start = (streakStart == null || streakStart.isAfter(now))
        ? now
        : streakStart;
    final safeMoney = dailyMoneyCost < 0 ? 0.0 : dailyMoneyCost;
    final safeMinutes = dailyMinutesSpent < 0 ? 0 : dailyMinutesSpent;

    final tracker = AddictionTracker(
      id: now.microsecondsSinceEpoch.toString(),
      name: cleanName,
      streakStart: start,
      bestStreakSeconds: now.difference(start).inSeconds.clamp(0, 1 << 31),
      dailyMoneyCost: safeMoney,
      dailyMinutesSpent: safeMinutes,
    );
    _backfillCleanDays(tracker, now);
    _data.addictions.add(tracker);
    _data.activeAddictionId = tracker.id;
    _now = now;
    _elapsed = tracker.elapsedAt(now);
    _persist();
    notifyListeners();
    return true;
  }

  bool updateAddiction({
    required String id,
    required String name,
    DateTime? streakStart,
    required double dailyMoneyCost,
    required int dailyMinutesSpent,
  }) {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return false;
    final idx = _data.addictions.indexWhere((a) => a.id == id);
    if (idx == -1) return false;
    final now = DateTime.now();
    final tracker = _data.addictions[idx];
    tracker.name = cleanName;
    if (streakStart != null) {
      tracker.streakStart = streakStart.isAfter(now) ? now : streakStart;
      tracker.previousStreakStart = null;
      tracker.previousStreakDayKey = null;
    }
    tracker.dailyMoneyCost = dailyMoneyCost < 0 ? 0.0 : dailyMoneyCost;
    tracker.dailyMinutesSpent = dailyMinutesSpent < 0 ? 0 : dailyMinutesSpent;
    _now = now;
    _elapsed = activeAddiction.elapsedAt(now);
    _updateAllBestStreaks(now);
    _persist();
    notifyListeners();
    return true;
  }

  bool deleteAddiction(String id) {
    if (_data.addictions.length <= 1) return false;
    final before = _data.addictions.length;
    _data.addictions.removeWhere((a) => a.id == id);
    if (_data.addictions.length == before) return false;
    if (!_data.addictions.any((a) => a.id == _data.activeAddictionId)) {
      _data.activeAddictionId = _data.addictions.first.id;
    }
    _now = DateTime.now();
    _elapsed = activeAddiction.elapsedAt(_now);
    _persist();
    notifyListeners();
    return true;
  }

  void completeOnboarding({
    String? addictionName,
    double dailyMoneyCost = 0,
    int dailyMinutesSpent = 0,
    required DateTime streakStart,
    required List<String> triggers,
    required String manifesto,
  }) {
    final now = DateTime.now();
    final tracker = activeAddiction;
    _data.onboardingCompleted = true;
    final cleanName = (addictionName ?? '').trim();
    if (cleanName.isNotEmpty) {
      tracker.name = cleanName;
    }
    tracker.dailyMoneyCost = dailyMoneyCost < 0 ? 0.0 : dailyMoneyCost;
    tracker.dailyMinutesSpent = dailyMinutesSpent < 0 ? 0 : dailyMinutesSpent;
    tracker.streakStart = streakStart.isAfter(now) ? now : streakStart;
    tracker.previousStreakStart = null;
    tracker.previousStreakDayKey = null;
    _data.primaryTriggers = triggers.isEmpty ? ['Gece Geç Saat'] : triggers;

    final cleanManifesto = manifesto.trim();
    if (cleanManifesto.isNotEmpty) {
      _data.manifesto = cleanManifesto;
      if (!_data.reasons.contains(cleanManifesto)) {
        _data.reasons.insert(0, cleanManifesto);
      }
    }

    _backfillCleanDays(tracker, now);
    _syncElapsed(persistIfBest: false);
    _updateAllBestStreaks(now);
    _persist();
    notifyListeners();
  }

  void updateStreakStart(DateTime newStart) {
    final now = DateTime.now();
    final tracker = activeAddiction;
    tracker.streakStart = newStart.isAfter(now) ? now : newStart;
    tracker.previousStreakStart = null;
    tracker.previousStreakDayKey = null;
    _now = now;
    _elapsed = tracker.elapsedAt(now);
    _updateAllBestStreaks(now);
    _persist();
    notifyListeners();
  }

  void updatePrimaryTriggers(List<String> triggers) {
    _data.primaryTriggers = triggers.isEmpty ? ['Gece Geç Saat'] : triggers;
    _persist();
    notifyListeners();
  }

  /// Returns true if reverting today's relapse restored the previous streak start.
  bool setDayStatus(DateTime date, DayStatus? status) {
    final now = DateTime.now();
    final todayKey = GtdSnapshot.dayKeyOf(now);
    final key = GtdSnapshot.dayKeyOf(date);
    final tracker = activeAddiction;
    final prev = tracker.dayLogs[key];
    bool restoredStreak = false;

    if (status == null) {
      tracker.dayLogs.remove(key);
    } else {
      tracker.dayLogs[key] = status;
      if (prev == null &&
          (status == DayStatus.clean || status == DayStatus.tough)) {
        _data.disciplineXp += 15;
      }
    }

    if (key == todayKey) {
      if (prev == DayStatus.relapse && status != DayStatus.relapse) {
        if (tracker.previousStreakStart != null &&
            tracker.previousStreakDayKey == todayKey) {
          tracker.streakStart = tracker.previousStreakStart!;
          tracker.previousStreakStart = null;
          tracker.previousStreakDayKey = null;
          final idx = tracker.relapses.indexWhere(
            (r) => GtdSnapshot.dayKeyOf(r.date) == todayKey,
          );
          if (idx != -1) {
            tracker.relapses.removeAt(idx);
          }
          _now = now;
          _elapsed = tracker.elapsedAt(now);
          _updateAllBestStreaks(now);
          restoredStreak = true;
        }
      } else if (prev != DayStatus.relapse && status == DayStatus.relapse) {
        _updateAllBestStreaks(now);
        if (tracker.previousStreakDayKey != todayKey) {
          tracker.previousStreakStart = tracker.streakStart;
          tracker.previousStreakDayKey = todayKey;
        }
        tracker.streakStart = now;
        _now = now;
        _elapsed = Duration.zero;
      }
    }

    _persist();
    notifyListeners();
    return restoredStreak;
  }

  void lockDailyPledge() {
    if (isDailyPledgeLocked) return;
    _data.pledgeDayKey = GtdSnapshot.dayKeyOf(DateTime.now());
    _data.disciplineXp += 50;
    _persist();
    notifyListeners();
  }

  /// Returns true if recorded, false if still inside the spam-prevention cooldown.
  bool recordConqueredUrge() {
    if (!canRecordConqueredUrge) return false;
    _data.urgesConquered += 1;
    _data.disciplineXp += 25;
    _data.lastUrgeRecordedAt = DateTime.now();
    _persist();
    notifyListeners();
    return true;
  }

  void recordRelapse({
    required String trigger,
    required int intensity,
    required String note,
  }) {
    final now = DateTime.now();
    final todayKey = GtdSnapshot.dayKeyOf(now);
    final tracker = activeAddiction;
    _now = now;
    _elapsed = tracker.elapsedAt(now);
    _updateAllBestStreaks(now);

    if (tracker.previousStreakDayKey != todayKey) {
      tracker.previousStreakStart = tracker.streakStart;
      tracker.previousStreakDayKey = todayKey;
    }

    tracker.relapses.insert(
      0,
      RelapseEntry(
        date: now,
        trigger: trigger,
        intensity: intensity,
        note: note.trim().isEmpty ? 'Not girilmedi.' : note.trim(),
        lostStreakDays: _elapsed.inDays,
      ),
    );
    tracker.dayLogs[todayKey] = DayStatus.relapse;
    tracker.streakStart = now;
    _elapsed = Duration.zero;
    _persist();
    notifyListeners();
  }

  void updateManifesto(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    _data.manifesto = trimmed;
    _persist();
    notifyListeners();
  }

  void addReason(String reason) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty || _data.reasons.contains(trimmed)) return;
    _data.reasons.insert(0, trimmed);
    _persist();
    notifyListeners();
  }

  void removeReason(String reason) {
    _data.reasons.remove(reason);
    _persist();
    notifyListeners();
  }

  bool addCategory(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) return false;
    final exists = _data.taskCategories.any(
      (c) => c.toLowerCase() == clean.toLowerCase(),
    );
    if (exists) return false;
    _data.taskCategories.add(clean);
    _persist();
    notifyListeners();
    return true;
  }

  bool deleteCategory(String category) {
    if (_data.taskCategories.length <= 1) return false;
    final removed = _data.taskCategories.remove(category);
    if (!removed) return false;
    final fallback = _data.taskCategories.first;
    for (int i = 0; i < _data.tasks.length; i++) {
      final t = _data.tasks[i];
      if (t.category == category) {
        _data.tasks[i] = DisciplineTask(
          id: t.id,
          title: t.title,
          category: fallback,
          xp: t.xp,
          isDone: t.isDone,
          completedDays: Set<String>.from(t.completedDays),
          bestStreak: t.bestStreak,
        );
      }
    }
    _persist();
    notifyListeners();
    return true;
  }

  void toggleTask(String id) {
    final now = DateTime.now();
    final todayKey = GtdSnapshot.dayKeyOf(now);
    for (final task in _data.tasks) {
      if (task.id == id) {
        task.isDone = !task.isDone;
        if (task.isDone) {
          task.completedDays.add(todayKey);
          final streak = task.currentStreakAt(now);
          if (streak > task.bestStreak) {
            task.bestStreak = streak;
          }
          _data.disciplineXp += task.xp;
        } else {
          task.completedDays.remove(todayKey);
          _data.disciplineXp -= task.xp;
        }
        if (_data.disciplineXp < 0) _data.disciplineXp = 0;
        _now = now;
        _persist();
        notifyListeners();
        return;
      }
    }
  }

  void setTaskCompletionOnDate(String id, DateTime date, bool done) {
    final key = GtdSnapshot.dayKeyOf(date);
    final now = DateTime.now();
    final todayKey = GtdSnapshot.dayKeyOf(now);
    for (final task in _data.tasks) {
      if (task.id == id) {
        if (done) {
          task.completedDays.add(key);
        } else {
          task.completedDays.remove(key);
        }
        if (key == todayKey) {
          task.isDone = done;
        }
        final streak = task.currentStreakAt(now);
        if (streak > task.bestStreak) {
          task.bestStreak = streak;
        }
        _now = now;
        _persist();
        notifyListeners();
        return;
      }
    }
  }

  void addTask({
    required String title,
    required String category,
    required int xp,
  }) {
    final trimmed = title.trim();
    final cleanCategory = normalizeTaskCategory(category);
    if (trimmed.isEmpty) return;
    if (!_data.taskCategories.contains(cleanCategory)) {
      _data.taskCategories.add(cleanCategory);
    }
    _data.tasks.add(
      DisciplineTask(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: trimmed,
        category: cleanCategory,
        xp: xp,
      ),
    );
    _persist();
    notifyListeners();
  }

  void deleteTask(String id) {
    _data.tasks.removeWhere((t) => t.id == id);
    _persist();
    notifyListeners();
  }

  String _normalizeDomain(String raw) {
    var clean = raw
        .trim()
        .toLowerCase()
        .replaceAll('https://', '')
        .replaceAll('http://', '');
    final slashIdx = clean.indexOf('/');
    if (slashIdx != -1) clean = clean.substring(0, slashIdx);
    final colonIdx = clean.indexOf(':');
    if (colonIdx != -1) clean = clean.substring(0, colonIdx);
    return clean.replaceFirst(RegExp(r'^www\.'), '');
  }

  void addBlockedDomain(String raw) {
    final clean = _normalizeDomain(raw);
    if (clean.isEmpty || _data.blockedDomains.contains(clean)) return;
    _data.blockedDomains.insert(0, clean);
    _persist();
    unawaited(_native.updateBlockedDomains(_data.blockedDomains));
    notifyListeners();
  }

  int addDomainPack(List<String> domains) {
    int added = 0;
    for (final raw in domains) {
      final clean = _normalizeDomain(raw);
      if (clean.isEmpty || _data.blockedDomains.contains(clean)) continue;
      _data.blockedDomains.add(clean);
      added += 1;
    }
    if (added > 0) {
      _persist();
      unawaited(_native.updateBlockedDomains(_data.blockedDomains));
      notifyListeners();
    }
    return added;
  }

  bool removeBlockedDomain(String domain) {
    if (isStrictModeLocked) return false;
    final removed = _data.blockedDomains.remove(domain);
    if (!removed) return false;
    _persist();
    unawaited(_native.updateBlockedDomains(_data.blockedDomains));
    notifyListeners();
    return true;
  }

  // ==================== FOCUS TIMER (WALL-CLOCK) ====================
  void setFocusPreset(int minutes) {
    final clamped = minutes.clamp(1, 360);
    _focusTimer?.cancel();
    _isFocusRunning = false;
    _focusEndTime = null;
    _focusPresetMinutes = clamped;
    _focusSecondsLeft = clamped * 60;
    unawaited(_native.cancelFocusNotification());
    notifyListeners();
  }

  void syncFocusTimer() {
    if (!_isFocusRunning || _focusEndTime == null) return;
    final diffMs = _focusEndTime!.difference(DateTime.now()).inMilliseconds;
    if (diffMs <= 0) {
      completeFocusSession();
    } else {
      final remaining = (diffMs + 999) ~/ 1000;
      if (remaining != _focusSecondsLeft) {
        _focusSecondsLeft = remaining;
        notifyListeners();
      }
    }
  }

  void toggleFocusTimer() {
    if (_isFocusRunning) {
      syncFocusTimer();
      _focusTimer?.cancel();
      _isFocusRunning = false;
      _focusEndTime = null;
      unawaited(_native.cancelFocusNotification());
      notifyListeners();
      return;
    }
    if (_focusSecondsLeft <= 0) {
      _focusSecondsLeft = _focusPresetMinutes * 60;
    }
    _isFocusRunning = true;
    _focusEndTime = DateTime.now().add(Duration(seconds: _focusSecondsLeft));
    unawaited(
      _native.scheduleFocusNotification(
        delaySeconds: _focusSecondsLeft,
        minutes: _focusPresetMinutes,
      ),
    );
    notifyListeners();
    _focusTimer?.cancel();
    _focusTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      syncFocusTimer();
    });
  }

  void resetFocusTimer() {
    _focusTimer?.cancel();
    _isFocusRunning = false;
    _focusEndTime = null;
    _focusSecondsLeft = _focusPresetMinutes * 60;
    unawaited(_native.cancelFocusNotification());
    notifyListeners();
  }

  void completeFocusSession() {
    _focusTimer?.cancel();
    final now = DateTime.now();
    final todayKey = GtdSnapshot.dayKeyOf(now);
    final earnedXp = _focusPresetMinutes >= 50 ? 60 : 35;
    _isFocusRunning = false;
    _focusEndTime = null;
    _data.focusMinutesToday += _focusPresetMinutes;
    _data.dailyFocusMinutes[todayKey] =
        (_data.dailyFocusMinutes[todayKey] ?? 0) + _focusPresetMinutes;
    _data.disciplineXp += earnedXp;
    _focusSecondsLeft = _focusPresetMinutes * 60;
    _now = now;
    _persist();
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _clockTimer?.cancel();
    _focusTimer?.cancel();
    super.dispose();
  }
}
