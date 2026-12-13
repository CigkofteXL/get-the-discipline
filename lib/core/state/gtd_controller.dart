import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/gtd_models.dart';
import '../storage/local_storage.dart';

class GtdController extends ChangeNotifier {
  GtdController({LocalStorage? storage}) : _storage = storage ?? LocalStorage();

  static const Duration urgeCooldown = Duration(minutes: 15);

  final LocalStorage _storage;

  GtdSnapshot _data = GtdSnapshot.initial();
  Duration _elapsed = Duration.zero;
  Timer? _clockTimer;
  bool _initialized = false;

  // Deep Work Focus Timer
  int _focusPresetMinutes = 50;
  int _focusSecondsLeft = 50 * 60;
  bool _isFocusRunning = false;
  Timer? _focusTimer;

  bool get initialized => _initialized;
  bool get onboardingCompleted => _data.onboardingCompleted;
  DateTime get streakStart => _data.streakStart;
  Duration get elapsed => _elapsed;
  Duration get bestStreak {
    final bestSec = _elapsed.inSeconds > _data.bestStreakSeconds
        ? _elapsed.inSeconds
        : _data.bestStreakSeconds;
    return Duration(seconds: bestSec);
  }

  String get formattedBestStreak {
    final b = bestStreak;
    if (b.inDays > 0) {
      final h = b.inHours % 24;
      return h > 0 ? '${b.inDays}g ${h}s' : '${b.inDays}g';
    }
    if (b.inHours > 0) {
      final m = b.inMinutes % 60;
      return m > 0 ? '${b.inHours}s ${m}dk' : '${b.inHours}s';
    }
    if (b.inMinutes > 0) {
      return '${b.inMinutes}dk';
    }
    return '${b.inSeconds}sn';
  }

  Duration get urgeCooldownRemaining {
    final last = _data.lastUrgeConqueredAt;
    if (last == null) return Duration.zero;
    final remaining = urgeCooldown - DateTime.now().difference(last);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool get canRecordUrge => urgeCooldownRemaining == Duration.zero;

  String get formattedUrgeCooldown {
    final r = urgeCooldownRemaining;
    final mins = r.inMinutes;
    final secs = (r.inSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  int get disciplineXp => _data.disciplineXp;
  int get urgesConquered => _data.urgesConquered;
  int get focusMinutesToday => _data.focusMinutesToday;
  String get manifesto => _data.manifesto;
  List<String> get primaryTriggers => List.unmodifiable(_data.primaryTriggers);
  List<String> get reasons => List.unmodifiable(_data.reasons);
  Map<String, DayStatus> get dayLogs => Map.unmodifiable(_data.dayLogs);
  List<String> get taskCategories => List.unmodifiable(_data.taskCategories);
  List<DisciplineTask> get tasks => List.unmodifiable(_data.tasks);
  List<RelapseEntry> get relapses => List.unmodifiable(_data.relapses);
  List<String> get blockedDomains => List.unmodifiable(_data.blockedDomains);

  int get focusPresetMinutes => _focusPresetMinutes;
  int get focusSecondsLeft => _focusSecondsLeft;
  bool get isFocusRunning => _isFocusRunning;

  bool get isDailyPledgeLocked =>
      _data.pledgeDayKey == GtdSnapshot.dayKeyOf(DateTime.now());

  DayStatus? get todayStatus =>
      _data.dayLogs[GtdSnapshot.dayKeyOf(DateTime.now())];

  DayStatus? statusForDate(DateTime date) =>
      _data.dayLogs[GtdSnapshot.dayKeyOf(date)];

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
    return _data.dayLogs.values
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

  Future<void> init() async {
    _data = await _storage.load();
    _checkDayRollover();
    _syncElapsed(persistIfBest: false, notify: false);
    _initialized = true;
    notifyListeners();

    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _checkDayRollover();
      _syncElapsed(persistIfBest: true, notify: true);
    });
  }

  void _checkDayRollover() {
    final todayKey = GtdSnapshot.dayKeyOf(DateTime.now());
    if (_data.lastActiveDayKey != todayKey) {
      for (final task in _data.tasks) {
        task.isDone = false;
      }
      _data.focusMinutesToday = 0;
      _data.lastActiveDayKey = todayKey;
      _persist();
    }
  }

  void _syncElapsed({required bool persistIfBest, required bool notify}) {
    final diff = DateTime.now().difference(_data.streakStart);
    _elapsed = diff.isNegative ? Duration.zero : diff;
    if (_elapsed.inSeconds > _data.bestStreakSeconds) {
      _data.bestStreakSeconds = _elapsed.inSeconds;
      if (persistIfBest && _elapsed.inSeconds % 30 == 0) {
        _persist();
      }
    }
    if (notify) {
      notifyListeners();
    }
  }

  Future<void> _persist() => _storage.save(_data);

  void completeOnboarding({
    required DateTime streakStart,
    required List<String> triggers,
    required String manifesto,
  }) {
    final now = DateTime.now();
    _data.onboardingCompleted = true;
    _data.streakStart = streakStart.isAfter(now) ? now : streakStart;
    _data.primaryTriggers = triggers.isEmpty ? ['Gece Geç Saat'] : triggers;

    final cleanManifesto = manifesto.trim();
    if (cleanManifesto.isNotEmpty) {
      _data.manifesto = cleanManifesto;
      if (!_data.reasons.contains(cleanManifesto)) {
        _data.reasons.insert(0, cleanManifesto);
      }
    }

    // Backfill calendar clean days from streakStart up to yesterday
    final startDay = DateTime(
      _data.streakStart.year,
      _data.streakStart.month,
      _data.streakStart.day,
    );
    final today = DateTime(now.year, now.month, now.day);
    final totalDays = today.difference(startDay).inDays.clamp(0, 365);
    for (int i = 0; i < totalDays; i++) {
      final d = startDay.add(Duration(days: i));
      final key = GtdSnapshot.dayKeyOf(d);
      _data.dayLogs.putIfAbsent(key, () => DayStatus.clean);
    }

    _syncElapsed(persistIfBest: false, notify: false);
    if (_elapsed.inSeconds > _data.bestStreakSeconds) {
      _data.bestStreakSeconds = _elapsed.inSeconds;
    }
    _persist();
    notifyListeners();
  }

  void updateStreakStart(DateTime newStart) {
    final now = DateTime.now();
    _data.streakStart = newStart.isAfter(now) ? now : newStart;
    _data.previousStreakStart = null;
    _data.previousBestStreakSeconds = null;
    _data.lastRelapseDayKey = null;
    _syncElapsed(persistIfBest: false, notify: false);
    if (_elapsed.inSeconds > _data.bestStreakSeconds) {
      _data.bestStreakSeconds = _elapsed.inSeconds;
    }
    _persist();
    notifyListeners();
  }

  void togglePrimaryTrigger(String trigger) {
    if (_data.primaryTriggers.contains(trigger)) {
      if (_data.primaryTriggers.length <= 1) return;
      _data.primaryTriggers.remove(trigger);
    } else {
      _data.primaryTriggers.add(trigger);
    }
    _persist();
    notifyListeners();
  }

  /// Returns true if changing today's status restored a previously reset streak.
  bool setDayStatus(DateTime date, DayStatus? status) {
    final now = DateTime.now();
    final key = GtdSnapshot.dayKeyOf(date);
    final todayKey = GtdSnapshot.dayKeyOf(now);
    final prev = _data.dayLogs[key];
    bool restoredStreak = false;

    if (prev == DayStatus.relapse &&
        status != DayStatus.relapse &&
        key == todayKey &&
        _data.previousStreakStart != null &&
        _data.lastRelapseDayKey == key) {
      _data.streakStart = _data.previousStreakStart!;
      if (_data.previousBestStreakSeconds != null) {
        _data.bestStreakSeconds = _data.previousBestStreakSeconds!;
      }
      if (_data.relapses.isNotEmpty &&
          GtdSnapshot.dayKeyOf(_data.relapses.first.date) == todayKey) {
        _data.relapses.removeAt(0);
      }
      _data.previousStreakStart = null;
      _data.previousBestStreakSeconds = null;
      _data.lastRelapseDayKey = null;
      _syncElapsed(persistIfBest: false, notify: false);
      restoredStreak = true;
    } else if (status == DayStatus.relapse &&
        prev != DayStatus.relapse &&
        key == todayKey) {
      _syncElapsed(persistIfBest: false, notify: false);
      _data.previousStreakStart = _data.streakStart;
      _data.previousBestStreakSeconds = _data.bestStreakSeconds;
      _data.lastRelapseDayKey = todayKey;
      _data.streakStart = now;
      _elapsed = Duration.zero;
    }

    if (status == null) {
      _data.dayLogs.remove(key);
    } else {
      _data.dayLogs[key] = status;
      if (prev == null &&
          (status == DayStatus.clean || status == DayStatus.tough)) {
        _data.disciplineXp += 15;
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

  /// Returns false if still inside the spam-protection cooldown window.
  bool recordConqueredUrge() {
    if (!canRecordUrge) return false;
    _data.urgesConquered += 1;
    _data.disciplineXp += 25;
    _data.lastUrgeConqueredAt = DateTime.now();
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
    _syncElapsed(persistIfBest: false, notify: false);

    // Keep the earliest pre-relapse start if user logs relapse again on same day
    if (_data.lastRelapseDayKey != todayKey ||
        _data.previousStreakStart == null) {
      _data.previousStreakStart = _data.streakStart;
      _data.previousBestStreakSeconds = _data.bestStreakSeconds;
      _data.lastRelapseDayKey = todayKey;
    }

    _data.relapses.insert(
      0,
      RelapseEntry(
        date: now,
        trigger: trigger,
        intensity: intensity,
        note: note.trim().isEmpty ? 'Not girilmedi.' : note.trim(),
        lostStreakDays: _elapsed.inDays,
      ),
    );
    _data.dayLogs[todayKey] = DayStatus.relapse;
    _data.streakStart = now;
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

  bool addTaskCategory(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    final exists = _data.taskCategories.any(
      (c) => c.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) return false;
    _data.taskCategories.add(trimmed);
    _persist();
    notifyListeners();
    return true;
  }

  void removeTaskCategory(String name) {
    if (kDefaultTaskCategories.contains(name)) return;
    if (_data.taskCategories.length <= 1) return;
    _data.taskCategories.remove(name);
    final fallback = _data.taskCategories.first;
    for (final task in _data.tasks) {
      if (task.category == name) {
        task.category = fallback;
      }
    }
    _persist();
    notifyListeners();
  }

  void toggleTask(String id) {
    for (final task in _data.tasks) {
      if (task.id == id) {
        task.isDone = !task.isDone;
        _data.disciplineXp += task.isDone ? task.xp : -task.xp;
        if (_data.disciplineXp < 0) _data.disciplineXp = 0;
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
    if (trimmed.isEmpty) return;
    final cleanCategory = normalizeTaskCategory(category);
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

  void addBlockedDomain(String raw) {
    final clean = raw
        .trim()
        .toLowerCase()
        .replaceAll('https://', '')
        .replaceAll('http://', '')
        .replaceAll('www.', '');
    if (clean.isEmpty || _data.blockedDomains.contains(clean)) return;
    _data.blockedDomains.insert(0, clean);
    _persist();
    notifyListeners();
  }

  void removeBlockedDomain(String domain) {
    _data.blockedDomains.remove(domain);
    _persist();
    notifyListeners();
  }

  void setFocusPreset(int minutes) {
    final clamped = minutes.clamp(1, 360);
    _focusTimer?.cancel();
    _isFocusRunning = false;
    _focusPresetMinutes = clamped;
    _focusSecondsLeft = clamped * 60;
    notifyListeners();
  }

  void toggleFocusTimer() {
    if (_isFocusRunning) {
      _focusTimer?.cancel();
      _isFocusRunning = false;
      notifyListeners();
      return;
    }
    _isFocusRunning = true;
    notifyListeners();
    _focusTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_focusSecondsLeft <= 1) {
        completeFocusSession();
      } else {
        _focusSecondsLeft -= 1;
        notifyListeners();
      }
    });
  }

  void resetFocusTimer() {
    _focusTimer?.cancel();
    _isFocusRunning = false;
    _focusSecondsLeft = _focusPresetMinutes * 60;
    notifyListeners();
  }

  void completeFocusSession() {
    _focusTimer?.cancel();
    final earnedXp = (_focusPresetMinutes * 0.8).round().clamp(5, 180);
    _isFocusRunning = false;
    _data.focusMinutesToday += _focusPresetMinutes;
    _data.disciplineXp += earnedXp;
    _focusSecondsLeft = _focusPresetMinutes * 60;
    _persist();
    notifyListeners();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _focusTimer?.cancel();
    super.dispose();
  }
}
