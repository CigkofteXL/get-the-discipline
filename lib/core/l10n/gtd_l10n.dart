import 'dart:ui';

import '../models/gtd_models.dart';

class GtdL10n {
  const GtdL10n({required this.isEn});

  final bool isEn;

  static bool resolveIsEnglish(String languageCode) {
    final clean = languageCode.trim().toLowerCase();
    if (clean == 'en') return true;
    if (clean == 'tr') return false;
    final systemLang =
        PlatformDispatcher.instance.locale.languageCode.toLowerCase();
    return systemLang != 'tr';
  }

  String t(String tr, String en) => isEn ? en : tr;

  List<String> get months => isEn
      ? const [
          'January',
          'February',
          'March',
          'April',
          'May',
          'June',
          'July',
          'August',
          'September',
          'October',
          'November',
          'December',
        ]
      : const [
          'Ocak',
          'Şubat',
          'Mart',
          'Nisan',
          'Mayıs',
          'Haziran',
          'Temmuz',
          'Ağustos',
          'Eylül',
          'Ekim',
          'Kasım',
          'Aralık',
        ];

  List<String> get weekdaysShort => isEn
      ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
      : const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

  List<String> get weekdaysTiny => isEn
      ? const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su']
      : const ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'];

  String daySuffix() => isEn ? 'd' : 'g';

  String formatDuration(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    if (!isEn) return formatDurationCompact(safe);
    if (safe < 60) return '${safe}s';
    final d = safe ~/ 86400;
    final h = (safe % 86400) ~/ 3600;
    final m = (safe % 3600) ~/ 60;
    if (d > 0) return h > 0 ? '${d}d ${h}h' : '$d days';
    if (h > 0) return m > 0 ? '${h}h ${m}m' : '$h hr';
    return '$m min';
  }

  String formatMinutes(int totalMinutes) {
    final safe = totalMinutes < 0 ? 0 : totalMinutes;
    if (!isEn) return formatMinutesCompact(safe);
    if (safe < 60) return '$safe min';
    final d = safe ~/ 1440;
    final h = (safe % 1440) ~/ 60;
    final m = safe % 60;
    if (d > 0) return h > 0 ? '${d}d ${h}h' : '$d days';
    return m > 0 ? '${h}h ${m}m' : '$h hr';
  }

  String formatCooldown(int minutes) {
    if (!isEn) {
      if (minutes < 60) return '$minutes dk';
      final h = minutes ~/ 60;
      final m = minutes % 60;
      return m > 0 ? '$h sa $m dk' : '$h saat';
    }
    if (minutes < 60) return '$minutes min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m > 0 ? '${h}h ${m}m' : (h == 1 ? '1 hour' : '$h hours');
  }

  String formatDaysSummary(List<int> days) {
    if (days.length == 7) return t('Her gün', 'Every day');
    if (days.length == 5 &&
        days.contains(1) &&
        days.contains(2) &&
        days.contains(3) &&
        days.contains(4) &&
        days.contains(5)) {
      return t('Hafta içi', 'Weekdays');
    }
    if (days.length == 2 && days.contains(6) && days.contains(7)) {
      return t('Hafta sonu', 'Weekends');
    }
    final labels = weekdaysShort;
    return days
        .where((d) => d >= 1 && d <= 7)
        .map((d) => labels[d - 1])
        .join(', ');
  }

  String gradeLabel(int totalScore) {
    if (totalScore >= 85) return t('ÇELİK İRADE', 'IRON WILL');
    if (totalScore >= 70) return t('DİSİPLİNLİ', 'DISCIPLINED');
    if (totalScore >= 50) return t('GELİŞİYOR', 'BUILDING');
    if (totalScore >= 25) return t('ISINIYOR', 'WARMING UP');
    return t('BAŞLANGIÇ', 'STARTING');
  }

  String milestoneTitle(Milestone m) {
    if (!isEn) return m.title;
    switch (m.days) {
      case 0:
        return 'BEGINNER';
      case 1:
        return 'FIRST STEP';
      case 3:
        return 'DAY 3';
      case 7:
        return '1 WEEK';
      case 14:
        return '2 WEEKS';
      case 30:
        return '1 MONTH';
      case 60:
        return '2 MONTHS';
      case 90:
        return '3 MONTHS';
      case 180:
        return '6 MONTHS';
      case 365:
        return '1 YEAR';
      default:
        return m.title;
    }
  }

  String milestoneSubtitle(Milestone m) {
    if (!isEn) return m.subtitle;
    switch (m.days) {
      case 0:
        return 'Complete your first 24 hours.';
      case 1:
        return 'First 24 hours completed.';
      case 3:
        return 'First resistance threshold passed.';
      case 7:
        return 'One full week in control.';
      case 14:
        return 'Breaking the urge cycle.';
      case 30:
        return 'New habit taking root.';
      case 60:
        return 'Focus and energy rising.';
      case 90:
        return '90-day clean streak.';
      case 180:
        return 'Discipline is part of life.';
      case 365:
        return 'One full year of control.';
      default:
        return m.subtitle;
    }
  }

  String triggerLabel(String raw) {
    if (!isEn) return raw;
    switch (raw) {
      case 'Gece Geç Saat':
        return 'Late Night';
      case 'Stres':
        return 'Stress';
      case 'Yalnızlık':
        return 'Loneliness';
      case 'Sosyal Medya':
        return 'Social Media';
      case 'Can Sıkıntısı':
        return 'Boredom';
      case 'Yorgunluk':
        return 'Fatigue';
      default:
        return raw;
    }
  }

  String categoryLabel(String raw) {
    if (!isEn) return raw;
    switch (raw) {
      case 'Beden':
        return 'Body';
      case 'Zihin':
        return 'Mind';
      case 'İş / Ders':
        return 'Work / Study';
      case 'İrade':
        return 'Willpower';
      default:
        return raw;
    }
  }

  String addictionLabel(String raw) {
    if (!isEn) return raw;
    switch (raw) {
      case 'Hedefim':
        return 'My Goal';
      case 'Sosyal Medya':
        return 'Social Media';
      case 'Sigara':
        return 'Smoking';
      case 'Kumar':
        return 'Gambling';
      case 'Oyun':
        return 'Gaming';
      case 'Şeker / Abur Cubur':
        return 'Sugar / Junk Food';
      default:
        return raw;
    }
  }

  String domainPackLabel(String raw) {
    if (!isEn) return raw;
    switch (raw) {
      case 'Sosyal Medya':
        return 'Social Media';
      case 'Video / Yayın':
        return 'Video / Streaming';
      case 'Bahis / Kumar':
        return 'Betting / Gambling';
      case 'Yetişkin İçerik':
        return 'Adult Content';
      default:
        return raw;
    }
  }

  String schedulePresetLabel(String raw) {
    if (!isEn) return raw;
    switch (raw) {
      case 'Ders Bloğu':
        return 'Study Block';
      case 'Gece Uykusu':
        return 'Night Sleep';
      case 'Sabah Odak':
        return 'Morning Focus';
      default:
        return raw;
    }
  }

  String dnsName(DnsProvider dns) {
    if (!isEn) return dns.name;
    if (dns.name.startsWith('Cloudflare Family')) {
      return 'Cloudflare Family (Recommended)';
    }
    return dns.name;
  }

  String dnsDescription(DnsProvider dns) {
    if (!isEn) return dns.description;
    if (dns.privateDnsHost.contains('cloudflare')) {
      return 'Fast blocking of adult content and malware.';
    }
    if (dns.privateDnsHost.contains('cleanbrowsing')) {
      return 'Blocks adult sites, proxies, and unsafe search.';
    }
    if (dns.privateDnsHost.contains('adguard')) {
      return 'Blocks adult content, ads, and trackers together.';
    }
    return 'Reliable family protection for routers and desktops.';
  }

  String reminderLabel(ReminderConfig r) {
    if (!isEn) return r.label;
    switch (r.id) {
      case 1001:
        return 'Morning Reminder';
      case 1002:
        return 'Evening Check-In';
      case 1003:
        return 'Risky Hour Alert';
      default:
        return r.label;
    }
  }

  String reminderBody(ReminderConfig r) {
    if (!isEn) return r.body;
    switch (r.id) {
      case 1001:
        return 'Review your goals and why you started.';
      case 1002:
        return 'Log your day on the calendar and finish daily tasks.';
      case 1003:
        return 'Avoid staying alone, put your phone down, finish clean.';
      default:
        return r.body;
    }
  }

  String defaultTaskTitle(String raw) {
    if (!isEn) return raw;
    switch (raw) {
      case 'Sabah telefonu eline almadan yataktan kalk':
        return 'Get out of bed without checking your phone';
      case 'Antrenman / fiziksel egzersiz yap':
        return 'Workout / physical exercise';
      case 'En az 2 saat odaklanma bloğu':
        return 'At least 2 hours of deep focus';
      case 'Gece 23:30 sonrası telefonu odadan çıkar':
        return 'Keep phone out of bedroom after 23:30';
      default:
        return raw;
    }
  }

  String defaultPanicAction(String raw) {
    if (!isEn) return raw;
    switch (raw) {
      case 'Telefonu bırak ve hemen ayağa kalk.':
        return 'Put your phone down and stand up immediately.';
      case 'Yüzünü ve enseni soğuk suyla yıka.':
        return 'Splash cold water on your face and neck.';
      case 'Hemen 20 şınav veya 30 squat çek.':
        return 'Do 20 push-ups or 30 squats right now.';
      case 'Yalnız olduğun odadan hemen çık.':
        return 'Leave the room you are alone in immediately.';
      default:
        return raw;
    }
  }

  String defaultManifesto(String raw) {
    if (!isEn) return raw;
    if (raw.startsWith('Anlık hazlar için geleceğimi ve özsaygımı satmayacağım.')) {
      return 'I will not trade my future and self-respect for cheap impulses. '
          'I will master my mind, time, and body.';
    }
    return raw;
  }

  String languageModeLabel(String code) {
    switch (code) {
      case 'tr':
        return 'Türkçe';
      case 'en':
        return 'English';
      default:
        return t('Sistem (Otomatik)', 'System (Auto)');
    }
  }
}
