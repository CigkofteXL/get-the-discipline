const List<String> kDefaultTaskCategories = [
  'Beden',
  'Zihin',
  'İş / Ders',
  'İrade',
];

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

class DisciplineTask {
  DisciplineTask({
    required this.id,
    required this.title,
    required this.category,
    required this.xp,
    this.isDone = false,
  });

  final String id;
  final String title;
  String category;
  final int xp;
  bool isDone;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'xp': xp,
        'isDone': isDone,
      };

  factory DisciplineTask.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'] as String? ?? 'İrade';
    return DisciplineTask(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      category: normalizeTaskCategory(rawCategory),
      xp: (json['xp'] as num?)?.toInt() ?? 20,
      isDone: json['isDone'] as bool? ?? false,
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
  Milestone(days: 3, title: 'KIVILCIM', subtitle: 'İlk direnç eşiği aşıldı.'),
  Milestone(days: 7, title: 'ÇELİK HAFTA', subtitle: 'Bir tam hafta tam kontrol.'),
  Milestone(days: 14, title: 'DİRENÇ', subtitle: 'Dürtü döngüsü kırılıyor.'),
  Milestone(days: 30, title: 'DEMİR İRADE', subtitle: 'Yeni alışkanlık yerleşiyor.'),
  Milestone(days: 60, title: 'BERRAKLIK', subtitle: 'Odak ve enerji yükseliyor.'),
  Milestone(days: 90, title: 'YENİDEN DOĞUŞ', subtitle: '90 günlük tam reset.'),
  Milestone(days: 180, title: 'USTALIK', subtitle: 'Disiplin kimliğin parçası.'),
  Milestone(days: 365, title: 'EFSANE', subtitle: 'Bir yıl kesintisiz hakimiyet.'),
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
    required this.streakStart,
    required this.bestStreakSeconds,
    required this.disciplineXp,
    required this.urgesConquered,
    required this.focusMinutesToday,
    required this.lastActiveDayKey,
    required this.pledgeDayKey,
    required this.manifesto,
    required this.primaryTriggers,
    required this.reasons,
    required this.dayLogs,
    required this.taskCategories,
    required this.tasks,
    required this.relapses,
    required this.blockedDomains,
    this.lastUrgeConqueredAt,
    this.previousStreakStart,
    this.previousBestStreakSeconds,
    this.lastRelapseDayKey,
  });

  bool onboardingCompleted;
  DateTime streakStart;
  int bestStreakSeconds;
  int disciplineXp;
  int urgesConquered;
  int focusMinutesToday;
  String lastActiveDayKey;
  String pledgeDayKey;
  String manifesto;
  List<String> primaryTriggers;
  List<String> reasons;
  Map<String, DayStatus> dayLogs;
  List<String> taskCategories;
  List<DisciplineTask> tasks;
  List<RelapseEntry> relapses;
  List<String> blockedDomains;
  DateTime? lastUrgeConqueredAt;
  DateTime? previousStreakStart;
  int? previousBestStreakSeconds;
  String? lastRelapseDayKey;

  static String dayKeyOf(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  factory GtdSnapshot.initial() {
    final now = DateTime.now();
    return GtdSnapshot(
      onboardingCompleted: false,
      streakStart: now,
      bestStreakSeconds: 0,
      disciplineXp: 0,
      urgesConquered: 0,
      focusMinutesToday: 0,
      lastActiveDayKey: dayKeyOf(now),
      pledgeDayKey: '',
      manifesto:
          'Anlık hazlar için geleceğimi ve özsaygımı satmayacağım. '
          'Zihnime, vaktime ve bedenime tam hakimiyet kuruyorum.',
      primaryTriggers: ['Gece Geç Saat', 'Stres'],
      reasons: [
        'Zihnimi geri kazanmak, özsaygımı ve geleceğimi korumak.',
      ],
      dayLogs: {},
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
          title: 'En az 2 saat derin odaklanma bloğu',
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
      relapses: [],
      blockedDomains: ['pornhub.com', 'xvideos.com', 'xnxx.com', 'onlyfans.com'],
    );
  }

  Map<String, dynamic> toJson() => {
        'onboardingCompleted': onboardingCompleted,
        'streakStart': streakStart.toIso8601String(),
        'bestStreakSeconds': bestStreakSeconds,
        'disciplineXp': disciplineXp,
        'urgesConquered': urgesConquered,
        'focusMinutesToday': focusMinutesToday,
        'lastActiveDayKey': lastActiveDayKey,
        'pledgeDayKey': pledgeDayKey,
        'manifesto': manifesto,
        'primaryTriggers': primaryTriggers,
        'reasons': reasons,
        'dayLogs': dayLogs.map((k, v) => MapEntry(k, v.name)),
        'taskCategories': taskCategories,
        'tasks': tasks.map((t) => t.toJson()).toList(),
        'relapses': relapses.map((r) => r.toJson()).toList(),
        'blockedDomains': blockedDomains,
        'lastUrgeConqueredAt': lastUrgeConqueredAt?.toIso8601String(),
        'previousStreakStart': previousStreakStart?.toIso8601String(),
        'previousBestStreakSeconds': previousBestStreakSeconds,
        'lastRelapseDayKey': lastRelapseDayKey,
      };

  factory GtdSnapshot.fromJson(Map<String, dynamic> json) {
    final fallback = GtdSnapshot.initial();
    final rawTasks = json['tasks'] as List<dynamic>?;
    final rawRelapses = json['relapses'] as List<dynamic>?;
    final rawDomains = json['blockedDomains'] as List<dynamic>?;
    final rawTriggers = json['primaryTriggers'] as List<dynamic>?;
    final rawReasons = json['reasons'] as List<dynamic>?;
    final rawCategories = json['taskCategories'] as List<dynamic>?;
    final rawLogs = json['dayLogs'] as Map<String, dynamic>?;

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

    final parsedTasks = rawTasks == null
        ? fallback.tasks
        : rawTasks
            .whereType<Map<String, dynamic>>()
            .map(DisciplineTask.fromJson)
            .toList();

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

    return GtdSnapshot(
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
      streakStart:
          DateTime.tryParse(json['streakStart'] as String? ?? '') ??
              fallback.streakStart,
      bestStreakSeconds: (json['bestStreakSeconds'] as num?)?.toInt() ?? 0,
      disciplineXp: (json['disciplineXp'] as num?)?.toInt() ?? 0,
      urgesConquered: (json['urgesConquered'] as num?)?.toInt() ?? 0,
      focusMinutesToday: (json['focusMinutesToday'] as num?)?.toInt() ?? 0,
      lastActiveDayKey:
          json['lastActiveDayKey'] as String? ?? fallback.lastActiveDayKey,
      pledgeDayKey: json['pledgeDayKey'] as String? ?? '',
      manifesto: json['manifesto'] as String? ?? fallback.manifesto,
      primaryTriggers: rawTriggers == null
          ? fallback.primaryTriggers
          : rawTriggers.map((e) => e.toString()).toList(),
      reasons: rawReasons == null
          ? fallback.reasons
          : rawReasons.map((e) => e.toString()).toList(),
      dayLogs: parsedLogs,
      taskCategories: parsedCategories,
      tasks: parsedTasks,
      relapses: rawRelapses == null
          ? []
          : rawRelapses
              .whereType<Map<String, dynamic>>()
              .map(RelapseEntry.fromJson)
              .toList(),
      blockedDomains: rawDomains == null
          ? fallback.blockedDomains
          : rawDomains.map((e) => e.toString()).toList(),
      lastUrgeConqueredAt: DateTime.tryParse(
        json['lastUrgeConqueredAt'] as String? ?? '',
      ),
      previousStreakStart: DateTime.tryParse(
        json['previousStreakStart'] as String? ?? '',
      ),
      previousBestStreakSeconds:
          (json['previousBestStreakSeconds'] as num?)?.toInt(),
      lastRelapseDayKey: json['lastRelapseDayKey'] as String?,
    );
  }
}
