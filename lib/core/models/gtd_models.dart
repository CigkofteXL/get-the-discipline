const List<String> kDefaultTaskCategories = [
  'Beden',
  'Zihin',
  'İş / Ders',
  'İrade',
];

const List<String> kAddictionPresets = [
  'PMO',
  'Sosyal Medya',
  'YouTube',
  'Sigara',
  'Kumar',
  'Oyun',
  'Şeker / Abur Cubur',
];

const List<String> kDefaultPanicActions = [
  'Telefonu bırak ve hemen ayağa kalk.',
  'Yüzünü ve enseni soğuk suyla yıka.',
  'Hemen 20 şınav veya 30 squat çek.',
  'Yalnız olduğun odadan hemen çık.',
];

class DomainPack {
  const DomainPack({
    required this.name,
    required this.domains,
  });

  final String name;
  final List<String> domains;
}

const List<DomainPack> kDomainPacks = [
  DomainPack(
    name: 'Sosyal Medya',
    domains: [
      'instagram.com',
      'tiktok.com',
      'x.com',
      'twitter.com',
      'reddit.com',
      'facebook.com',
      'snapchat.com',
    ],
  ),
  DomainPack(
    name: 'Video / Yayın',
    domains: [
      'youtube.com',
      'youtu.be',
      'twitch.tv',
      'kick.com',
      'dailymotion.com',
    ],
  ),
  DomainPack(
    name: 'Bahis / Kumar',
    domains: [
      'nesine.com',
      'bilyoner.com',
      'misli.com',
      'iddaa.com',
      'tuttur.com',
      'bet365.com',
      'stake.com',
    ],
  ),
  DomainPack(
    name: 'Yetişkin İçerik',
    domains: [
      'pornhub.com',
      'xvideos.com',
      'xnxx.com',
      'onlyfans.com',
      'xhamster.com',
      'redtube.com',
    ],
  ),
];

class RiskyHourInsight {
  const RiskyHourInsight({
    required this.startHour,
    required this.endHour,
    required this.count,
    required this.totalRelapses,
    required this.recommendedReminderHour,
    required this.recommendedReminderMinute,
  });

  final int startHour;
  final int endHour;
  final int count;
  final int totalRelapses;
  final int recommendedReminderHour;
  final int recommendedReminderMinute;

  String get windowLabel {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(startHour)}:00 – ${two(endHour % 24)}:00';
  }

  String get reminderTimeLabel {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(recommendedReminderHour)}:${two(recommendedReminderMinute)}';
  }

  int get percentage =>
      totalRelapses <= 0 ? 0 : ((count / totalRelapses) * 100).round();
}

class WeeklyDisciplineScore {
  const WeeklyDisciplineScore({
    required this.totalScore,
    required this.taskScore,
    required this.focusScore,
    required this.cleanScore,
    required this.weeklyTasksCompleted,
    required this.weeklyTaskTarget,
    required this.weeklyFocusMinutes,
    required this.weeklyCleanDays,
  });

  final int totalScore;
  final int taskScore;
  final int focusScore;
  final int cleanScore;
  final int weeklyTasksCompleted;
  final int weeklyTaskTarget;
  final int weeklyFocusMinutes;
  final int weeklyCleanDays;

  String get gradeLabel {
    if (totalScore >= 85) return 'DEMİR İRADE';
    if (totalScore >= 70) return 'SAĞLAM';
    if (totalScore >= 50) return 'GELİŞİYOR';
    if (totalScore >= 25) return 'DAĞINIK';
    return 'BAŞLANGIÇ';
  }
}

class HeatmapDayCell {
  const HeatmapDayCell({
    required this.date,
    required this.tasksDone,
    required this.totalTasks,
    required this.focusMinutes,
    required this.intensity,
  });

  final DateTime date;
  final int tasksDone;
  final int totalTasks;
  final int focusMinutes;
  /// 0 (none) to 4 (full discipline)
  final int intensity;
}

String normalizeTaskCategory(String raw) {
  switch (raw.trim()) {
    case 'beden':
      return 'Beden';
    case 'zihin':
      return 'Zihin';
    case 'calisma':
      return 'İş / Ders';
    case 'irade':
      return 'İrade';
    default:
      final trimmed = raw.trim();
      return trimmed.isEmpty ? 'İrade' : trimmed;
  }
}

String formatDurationCompact(int totalSeconds) {
  final safe = totalSeconds < 0 ? 0 : totalSeconds;
  if (safe < 60) return '$safe sn';
  final d = safe ~/ 86400;
  final h = (safe % 86400) ~/ 3600;
  final m = (safe % 3600) ~/ 60;
  if (d > 0) {
    return h > 0 ? '${d}g ${h}s' : '$d gün';
  }
  if (h > 0) {
    return m > 0 ? '${h}s ${m}dk' : '$h saat';
  }
  return '$m dk';
}

String formatMinutesCompact(int totalMinutes) {
  final safe = totalMinutes < 0 ? 0 : totalMinutes;
  if (safe < 60) return '$safe dk';
  final d = safe ~/ 1440;
  final h = (safe % 1440) ~/ 60;
  final m = safe % 60;
  if (d > 0) {
    return h > 0 ? '${d}g ${h}s' : '$d gün';
  }
  return m > 0 ? '${h}s ${m}dk' : '$h saat';
}

String formatMoneyTl(double amount) {
  if (amount <= 0) return '0 TL';
  if (amount < 10) {
    final fixed = amount.toStringAsFixed(1);
    final clean =
        fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
    return '$clean TL';
  }
  final rounded = amount.round().toString();
  final buffer = StringBuffer();
  for (int i = 0; i < rounded.length; i++) {
    final fromRight = rounded.length - i;
    if (i > 0 && fromRight % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(rounded[i]);
  }
  return '${buffer.toString()} TL';
}

enum DayStatus { clean, tough, relapse }

extension DayStatusExt on DayStatus {
  String get label {
    switch (this) {
      case DayStatus.clean:
        return 'Temiz';
      case DayStatus.tough:
        return 'Zorlandım';
      case DayStatus.relapse:
        return 'Bozdum';
    }
  }
}

class ReminderConfig {
  ReminderConfig({
    required this.id,
    required this.label,
    required this.title,
    required this.body,
    required this.hour,
    required this.minute,
    this.enabled = false,
  });

  final int id;
  final String label;
  final String title;
  final String body;
  int hour;
  int minute;
  bool enabled;

  String get formattedTime {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'title': title,
        'body': body,
        'hour': hour,
        'minute': minute,
        'enabled': enabled,
      };

  factory ReminderConfig.fromJson(Map<String, dynamic> json) {
    return ReminderConfig(
      id: (json['id'] as num?)?.toInt() ?? 1001,
      label: json['label'] as String? ?? 'Hatırlatıcı',
      title: json['title'] as String? ?? 'Get The Discipline',
      body: json['body'] as String? ?? 'Günlük kontrolünü unutma.',
      hour: ((json['hour'] as num?)?.toInt() ?? 21).clamp(0, 23),
      minute: ((json['minute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      enabled: json['enabled'] as bool? ?? false,
    );
  }
}

List<ReminderConfig> defaultReminders() => [
      ReminderConfig(
        id: 1001,
        label: 'Sabah Hatırlatması',
        title: 'Güne net başla',
        body: 'Bugünkü hedeflerine ve bırakma sebebine kısaca göz at.',
        hour: 8,
        minute: 0,
        enabled: false,
      ),
      ReminderConfig(
        id: 1002,
        label: 'Akşam Kontrolü',
        title: 'Gün sonu kontrolü',
        body: 'Bugünü takvime işleyip günlük görevlerini tamamla.',
        hour: 21,
        minute: 30,
        enabled: false,
      ),
      ReminderConfig(
        id: 1003,
        label: 'Riskli Saat Uyarısı',
        title: 'Dikkatli saatler',
        body: 'Yalnız kalma, telefonu elinden bırak ve günü temiz kapat.',
        hour: 22,
        minute: 30,
        enabled: false,
      ),
    ];

class DisciplineTask {
  DisciplineTask({
    required this.id,
    required this.title,
    required this.category,
    required this.xp,
    this.isDone = false,
    List<String>? completedDates,
    this.bestStreak = 0,
  }) : completedDates = completedDates ?? [];

  final String id;
  final String title;
  String category;
  final int xp;
  bool isDone;
  List<String> completedDates;
  int bestStreak;

  bool isDoneOn(String dayKey) => completedDates.contains(dayKey);

  int currentStreakAt(DateTime now) {
    if (completedDates.isEmpty) return 0;
    final dateSet = completedDates.toSet();
    final today = DateTime(now.year, now.month, now.day);
    final todayKey = GtdSnapshot.dayKeyOf(today);

    DateTime cursor = dateSet.contains(todayKey)
        ? today
        : today.subtract(const Duration(days: 1));

    int streak = 0;
    while (dateSet.contains(GtdSnapshot.dayKeyOf(cursor))) {
      streak += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int bestStreakAt(DateTime now) {
    final current = currentStreakAt(now);
    return current > bestStreak ? current : bestStreak;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'xp': xp,
        'isDone': isDone,
        'completedDates': completedDates,
        'bestStreak': bestStreak,
      };

  factory DisciplineTask.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'] as String? ?? 'İrade';
    final rawDates = json['completedDates'] as List<dynamic>?;
    final parsedDates = rawDates == null
        ? <String>[]
        : rawDates
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toSet()
            .toList()
      ..sort();
    final parsedDone = json['isDone'] as bool? ?? false;
    final parsedBest = (json['bestStreak'] as num?)?.toInt() ?? 0;

    return DisciplineTask(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      category: normalizeTaskCategory(rawCategory),
      xp: (json['xp'] as num?)?.toInt() ?? 20,
      isDone: parsedDone,
      completedDates: parsedDates,
      bestStreak: parsedBest < 0 ? 0 : parsedBest,
    );
  }
}

class RelapseEntry {
  RelapseEntry({
    required this.date,
    required this.trigger,
    required this.intensity,
    required this.note,
    required this.lostStreakDays,
  });

  final DateTime date;
  final String trigger;
  final int intensity;
  final String note;
  final int lostStreakDays;

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'trigger': trigger,
        'intensity': intensity,
        'note': note,
        'lostStreakDays': lostStreakDays,
      };

  factory RelapseEntry.fromJson(Map<String, dynamic> json) {
    return RelapseEntry(
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      trigger: json['trigger'] as String? ?? 'Diğer',
      intensity: (json['intensity'] as num?)?.toInt() ?? 3,
      note: json['note'] as String? ?? '',
      lostStreakDays: (json['lostStreakDays'] as num?)?.toInt() ?? 0,
    );
  }
}

class AddictionTracker {
  AddictionTracker({
    required this.id,
    required this.name,
    required this.streakStart,
    this.bestStreakSeconds = 0,
    this.previousStreakStart,
    this.previousStreakDayKey,
    this.dailyMoneyCost = 0,
    this.dailyMinutesSpent = 0,
    Map<String, DayStatus>? dayLogs,
    List<RelapseEntry>? relapses,
  })  : dayLogs = dayLogs ?? {},
        relapses = relapses ?? [];

  final String id;
  String name;
  DateTime streakStart;
  int bestStreakSeconds;
  DateTime? previousStreakStart;
  String? previousStreakDayKey;
  double dailyMoneyCost;
  int dailyMinutesSpent;
  Map<String, DayStatus> dayLogs;
  List<RelapseEntry> relapses;

  Duration elapsedAt(DateTime now) {
    final diff = now.difference(streakStart);
    return diff.isNegative ? Duration.zero : diff;
  }

  double savedMoneyAt(DateTime now) {
    if (dailyMoneyCost <= 0) return 0;
    return dailyMoneyCost * (elapsedAt(now).inSeconds / 86400.0);
  }

  int savedMinutesAt(DateTime now) {
    if (dailyMinutesSpent <= 0) return 0;
    return (dailyMinutesSpent * (elapsedAt(now).inSeconds / 86400.0)).floor();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'streakStart': streakStart.toIso8601String(),
        'bestStreakSeconds': bestStreakSeconds,
        'previousStreakStart': previousStreakStart?.toIso8601String(),
        'previousStreakDayKey': previousStreakDayKey,
        'dailyMoneyCost': dailyMoneyCost,
        'dailyMinutesSpent': dailyMinutesSpent,
        'dayLogs': dayLogs.map((k, v) => MapEntry(k, v.name)),
        'relapses': relapses.map((r) => r.toJson()).toList(),
      };

  static Map<String, DayStatus> parseDayLogs(Map<String, dynamic>? rawLogs) {
    final parsedLogs = <String, DayStatus>{};
    if (rawLogs != null) {
      rawLogs.forEach((key, value) {
        final name = value.toString();
        final match = DayStatus.values.where((s) => s.name == name);
        if (match.isNotEmpty) {
          parsedLogs[key] = match.first;
        }
      });
    }
    return parsedLogs;
  }

  factory AddictionTracker.fromJson(Map<String, dynamic> json) {
    final rawRelapses = json['relapses'] as List<dynamic>?;
    final rawLogs = json['dayLogs'] as Map<String, dynamic>?;
    final parsedMoney = (json['dailyMoneyCost'] as num?)?.toDouble() ?? 0;
    final parsedMinutes = (json['dailyMinutesSpent'] as num?)?.toInt() ?? 0;
    final rawName = (json['name'] as String? ?? '').trim();

    return AddictionTracker(
      id: (json['id'] as String? ?? '').trim().isEmpty
          ? DateTime.now().microsecondsSinceEpoch.toString()
          : (json['id'] as String).trim(),
      name: rawName.isEmpty ? 'Sayaç' : rawName,
      streakStart: DateTime.tryParse(json['streakStart'] as String? ?? '') ??
          DateTime.now(),
      bestStreakSeconds: (json['bestStreakSeconds'] as num?)?.toInt() ?? 0,
      previousStreakStart: DateTime.tryParse(
        json['previousStreakStart'] as String? ?? '',
      ),
      previousStreakDayKey: json['previousStreakDayKey'] as String?,
      dailyMoneyCost: parsedMoney < 0 ? 0 : parsedMoney,
      dailyMinutesSpent: parsedMinutes < 0 ? 0 : parsedMinutes,
      dayLogs: parseDayLogs(rawLogs),
      relapses: rawRelapses == null
          ? []
          : rawRelapses
              .whereType<Map<String, dynamic>>()
              .map(RelapseEntry.fromJson)
              .toList(),
    );
  }
}

class Milestone {
  const Milestone({
    required this.days,
    required this.title,
    required this.subtitle,
  });

  final int days;
  final String title;
  final String subtitle;
}

class DnsProvider {
  const DnsProvider({
    required this.name,
    required this.privateDnsHost,
    required this.ipv4,
    required this.description,
  });

  final String name;
  final String privateDnsHost;
  final String ipv4;
  final String description;
}

const List<Milestone> kMilestones = [
  Milestone(days: 1, title: 'İLK ADIM', subtitle: 'İlk 24 saat tamamlandı.'),
  Milestone(days: 3, title: '3. GÜN', subtitle: 'İlk direnç eşiği aşıldı.'),
  Milestone(days: 7, title: '1 HAFTA', subtitle: 'Bir tam hafta kontrol.'),
  Milestone(days: 14, title: '2 HAFTA', subtitle: 'Dürtü döngüsü kırılıyor.'),
  Milestone(days: 30, title: '1 AY', subtitle: 'Yeni alışkanlık yerleşiyor.'),
  Milestone(days: 60, title: '2 AY', subtitle: 'Odak ve enerji yükseliyor.'),
  Milestone(days: 90, title: '3 AY', subtitle: '90 günlük temiz seri.'),
  Milestone(days: 180, title: '6 AY', subtitle: 'Disiplin hayatın parçası.'),
  Milestone(days: 365, title: '1 YIL', subtitle: 'Bir yıl kesintisiz kontrol.'),
];

const List<String> kTriggers = [
  'Gece Geç Saat',
  'Stres',
  'Yalnızlık',
  'Sosyal Medya',
  'Can Sıkıntısı',
  'Yorgunluk',
];

const List<DnsProvider> kDnsProviders = [
  DnsProvider(
    name: 'Cloudflare Family (Önerilen)',
    privateDnsHost: 'family.cloudflare-dns.com',
    ipv4: '1.1.1.3 / 1.0.0.3',
    description: 'Yetişkin içerik ve zararlı yazılımları çok hızlı engeller.',
  ),
  DnsProvider(
    name: 'CleanBrowsing Adult Filter',
    privateDnsHost: 'adult-filter-dns.cleanbrowsing.org',
    ipv4: '185.228.168.10',
    description: 'Yetişkin siteleri, proxy ve güvenli olmayan aramaları engeller.',
  ),
  DnsProvider(
    name: 'AdGuard Family Protection',
    privateDnsHost: 'family.adguard-dns.com',
    ipv4: '94.140.14.15',
    description: 'Yetişkin içerik, reklam ve takipçileri tek adreste engeller.',
  ),
  DnsProvider(
    name: 'OpenDNS FamilyShield',
    privateDnsHost: 'doh.familyshield.opendns.com',
    ipv4: '208.67.222.123',
    description: 'Modem ve masaüstü için kararlı aile koruması.',
  ),
];

class GtdSnapshot {
  GtdSnapshot({
    required this.onboardingCompleted,
    required this.addictions,
    required this.activeAddictionId,
    this.lastUrgeRecordedAt,
    required this.disciplineXp,
    required this.urgesConquered,
    required this.focusMinutesToday,
    Map<String, int>? focusMinutesByDay,
    required this.lastActiveDayKey,
    required this.pledgeDayKey,
    required this.manifesto,
    required this.primaryTriggers,
    required this.reasons,
    required this.taskCategories,
    required this.tasks,
    required this.blockedDomains,
    List<ReminderConfig>? reminders,
    List<String>? panicActions,
    this.appPin = '',
    this.discreetMode = false,
  })  : focusMinutesByDay = focusMinutesByDay ?? {},
        reminders = reminders ?? defaultReminders(),
        panicActions = panicActions ?? List<String>.from(kDefaultPanicActions);

  bool onboardingCompleted;
  List<AddictionTracker> addictions;
  String activeAddictionId;
  DateTime? lastUrgeRecordedAt;
  int disciplineXp;
  int urgesConquered;
  int focusMinutesToday;
  Map<String, int> focusMinutesByDay;
  String lastActiveDayKey;
  String pledgeDayKey;
  String manifesto;
  List<String> primaryTriggers;
  List<String> reasons;
  List<String> taskCategories;
  List<DisciplineTask> tasks;
  List<String> blockedDomains;
  List<ReminderConfig> reminders;
  List<String> panicActions;
  String appPin;
  bool discreetMode;

  AddictionTracker get activeAddiction {
    if (addictions.isEmpty) {
      final created = AddictionTracker(
        id: 'default',
        name: 'Hedefim',
        streakStart: DateTime.now(),
      );
      addictions.add(created);
      activeAddictionId = created.id;
      return created;
    }
    return addictions.firstWhere(
      (a) => a.id == activeAddictionId,
      orElse: () => addictions.first,
    );
  }

  static String dayKeyOf(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  factory GtdSnapshot.initial() {
    final now = DateTime.now();
    final defaultTracker = AddictionTracker(
      id: 'default',
      name: 'Hedefim',
      streakStart: now,
    );
    return GtdSnapshot(
      onboardingCompleted: false,
      addictions: [defaultTracker],
      activeAddictionId: defaultTracker.id,
      lastUrgeRecordedAt: null,
      disciplineXp: 0,
      urgesConquered: 0,
      focusMinutesToday: 0,
      focusMinutesByDay: {},
      lastActiveDayKey: dayKeyOf(now),
      pledgeDayKey: '',
      manifesto:
          'Anlık hazlar için geleceğimi ve özsaygımı satmayacağım. '
          'Zihnime, vaktime ve bedenime hakim olacağım.',
      primaryTriggers: ['Gece Geç Saat', 'Stres'],
      reasons: [
        'Zihnimi geri kazanmak, özsaygımı ve geleceğimi korumak.',
      ],
      taskCategories: List<String>.from(kDefaultTaskCategories),
      tasks: [
        DisciplineTask(
          id: 't1',
          title: 'Sabah telefonu eline almadan yataktan kalk',
          category: 'İrade',
          xp: 25,
        ),
        DisciplineTask(
          id: 't2',
          title: 'Antrenman / fiziksel egzersiz yap',
          category: 'Beden',
          xp: 30,
        ),
        DisciplineTask(
          id: 't3',
          title: 'En az 2 saat odaklanma bloğu',
          category: 'İş / Ders',
          xp: 35,
        ),
        DisciplineTask(
          id: 't4',
          title: 'Gece 23:30 sonrası telefonu odadan çıkar',
          category: 'İrade',
          xp: 25,
        ),
      ],
      blockedDomains: ['pornhub.com', 'xvideos.com', 'xnxx.com', 'onlyfans.com'],
      reminders: defaultReminders(),
      panicActions: List<String>.from(kDefaultPanicActions),
      appPin: '',
      discreetMode: false,
    );
  }

  Map<String, dynamic> toJson() => {
        'onboardingCompleted': onboardingCompleted,
        'addictions': addictions.map((a) => a.toJson()).toList(),
        'activeAddictionId': activeAddiction.id,
        'lastUrgeRecordedAt': lastUrgeRecordedAt?.toIso8601String(),
        'disciplineXp': disciplineXp,
        'urgesConquered': urgesConquered,
        'focusMinutesToday': focusMinutesToday,
        'focusMinutesByDay': focusMinutesByDay,
        'lastActiveDayKey': lastActiveDayKey,
        'pledgeDayKey': pledgeDayKey,
        'manifesto': manifesto,
        'primaryTriggers': primaryTriggers,
        'reasons': reasons,
        'taskCategories': taskCategories,
        'tasks': tasks.map((t) => t.toJson()).toList(),
        'blockedDomains': blockedDomains,
        'reminders': reminders.map((r) => r.toJson()).toList(),
        'panicActions': panicActions,
        'appPin': appPin,
        'discreetMode': discreetMode,
      };

  factory GtdSnapshot.fromJson(Map<String, dynamic> json) {
    final fallback = GtdSnapshot.initial();
    final rawTasks = json['tasks'] as List<dynamic>?;
    final rawDomains = json['blockedDomains'] as List<dynamic>?;
    final rawTriggers = json['primaryTriggers'] as List<dynamic>?;
    final rawReasons = json['reasons'] as List<dynamic>?;
    final rawCategories = json['taskCategories'] as List<dynamic>?;
    final rawAddictions = json['addictions'] as List<dynamic>?;
    final rawReminders = json['reminders'] as List<dynamic>?;
    final rawPanicActions = json['panicActions'] as List<dynamic>?;
    final rawFocusByDay = json['focusMinutesByDay'] as Map<String, dynamic>?;

    List<AddictionTracker> parsedAddictions = [];
    if (rawAddictions != null && rawAddictions.isNotEmpty) {
      parsedAddictions = rawAddictions
          .whereType<Map<String, dynamic>>()
          .map(AddictionTracker.fromJson)
          .toList();
    }

    if (parsedAddictions.isEmpty) {
      final rawRelapses = json['relapses'] as List<dynamic>?;
      final rawLogs = json['dayLogs'] as Map<String, dynamic>?;
      parsedAddictions = [
        AddictionTracker(
          id: 'default',
          name: 'Hedefim',
          streakStart:
              DateTime.tryParse(json['streakStart'] as String? ?? '') ??
                  DateTime.now(),
          bestStreakSeconds:
              (json['bestStreakSeconds'] as num?)?.toInt() ?? 0,
          previousStreakStart: DateTime.tryParse(
            json['previousStreakStart'] as String? ?? '',
          ),
          previousStreakDayKey: (json['previousStreakDayKey'] ??
              json['lastRelapseDayKey']) as String?,
          dayLogs: AddictionTracker.parseDayLogs(rawLogs),
          relapses: rawRelapses == null
              ? []
              : rawRelapses
                  .whereType<Map<String, dynamic>>()
                  .map(RelapseEntry.fromJson)
                  .toList(),
        ),
      ];
    }

    final savedActiveId = json['activeAddictionId'] as String?;
    final resolvedActiveId = parsedAddictions.any((a) => a.id == savedActiveId)
        ? savedActiveId!
        : parsedAddictions.first.id;

    final parsedLastDayKey =
        json['lastActiveDayKey'] as String? ?? fallback.lastActiveDayKey;

    final parsedTasks = rawTasks == null
        ? fallback.tasks
        : rawTasks
            .whereType<Map<String, dynamic>>()
            .map(DisciplineTask.fromJson)
            .toList();

    // Backfill completedDates if migrating from older snapshot where isDone was true.
    for (final task in parsedTasks) {
      if (task.isDone && !task.completedDates.contains(parsedLastDayKey)) {
        task.completedDates.add(parsedLastDayKey);
        if (task.bestStreak < 1) task.bestStreak = 1;
      }
    }

    final parsedFocusByDay = <String, int>{};
    if (rawFocusByDay != null) {
      rawFocusByDay.forEach((key, value) {
        final mins = (value as num?)?.toInt() ?? 0;
        if (mins > 0) {
          parsedFocusByDay[key] = mins;
        }
      });
    }
    final parsedFocusToday = (json['focusMinutesToday'] as num?)?.toInt() ?? 0;
    if (parsedFocusToday > 0 &&
        (parsedFocusByDay[parsedLastDayKey] ?? 0) < parsedFocusToday) {
      parsedFocusByDay[parsedLastDayKey] = parsedFocusToday;
    }

    final parsedCategories = rawCategories == null
        ? List<String>.from(kDefaultTaskCategories)
        : rawCategories
            .map((e) => normalizeTaskCategory(e.toString()))
            .where((e) => e.isNotEmpty)
            .toSet()
            .toList();

    if (parsedCategories.isEmpty) {
      parsedCategories.addAll(kDefaultTaskCategories);
    }
    for (final task in parsedTasks) {
      if (!parsedCategories.contains(task.category)) {
        parsedCategories.add(task.category);
      }
    }

    final parsedReminders = rawReminders == null || rawReminders.isEmpty
        ? defaultReminders()
        : rawReminders
            .whereType<Map<String, dynamic>>()
            .map(ReminderConfig.fromJson)
            .toList();

    final parsedPanicActions = rawPanicActions == null
        ? List<String>.from(kDefaultPanicActions)
        : rawPanicActions
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();

    final rawPin = (json['appPin'] as String? ?? '').trim();
    final validPin = RegExp(r'^\d{4}$').hasMatch(rawPin) ? rawPin : '';

    return GtdSnapshot(
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
      addictions: parsedAddictions,
      activeAddictionId: resolvedActiveId,
      lastUrgeRecordedAt: DateTime.tryParse(
        (json['lastUrgeRecordedAt'] ?? json['lastUrgeConqueredAt'])
                as String? ??
            '',
      ),
      disciplineXp: (json['disciplineXp'] as num?)?.toInt() ?? 0,
      urgesConquered: (json['urgesConquered'] as num?)?.toInt() ?? 0,
      focusMinutesToday: parsedFocusToday,
      focusMinutesByDay: parsedFocusByDay,
      lastActiveDayKey: parsedLastDayKey,
      pledgeDayKey: json['pledgeDayKey'] as String? ?? '',
      manifesto: json['manifesto'] as String? ?? fallback.manifesto,
      primaryTriggers: rawTriggers == null
          ? fallback.primaryTriggers
          : rawTriggers.map((e) => e.toString()).toList(),
      reasons: rawReasons == null
          ? fallback.reasons
          : rawReasons.map((e) => e.toString()).toList(),
      taskCategories: parsedCategories,
      tasks: parsedTasks,
      blockedDomains: rawDomains == null
          ? fallback.blockedDomains
          : rawDomains.map((e) => e.toString()).toList(),
      reminders: parsedReminders,
      panicActions: parsedPanicActions.isEmpty
          ? List<String>.from(kDefaultPanicActions)
          : parsedPanicActions,
      appPin: validPin,
      discreetMode: json['discreetMode'] as bool? ?? false,
    );
  }
}
