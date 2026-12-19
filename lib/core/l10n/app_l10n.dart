import 'dart:ui';

import 'package:flutter/widgets.dart';

/// Lightweight, offline-first TR / EN localization helper.
/// Supports 'system' (auto-detect), 'tr', and 'en'.
class AppL10n {
  static String _languageCode = 'system';

  static String get languageCode => _languageCode;

  static void setLanguageCode(String code) {
    final normalized = code.trim().toLowerCase();
    if (normalized == 'tr' || normalized == 'en' || normalized == 'system') {
      _languageCode = normalized;
    } else {
      _languageCode = 'system';
    }
  }

  static Locale _systemLocale() {
    try {
      return WidgetsBinding.instance.platformDispatcher.locale;
    } catch (_) {
      return PlatformDispatcher.instance.locale;
    }
  }

  static bool get isEnglish {
    if (_languageCode == 'en') return true;
    if (_languageCode == 'tr') return false;
    final systemLang = _systemLocale().languageCode.toLowerCase();
    return systemLang != 'tr';
  }

  static bool get isTurkish => !isEnglish;

  static String t(String tr, String en) => isEnglish ? en : tr;

  static List<String> get months => isEnglish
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

  static List<String> get weekdaysShort2 => isEnglish
      ? const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su']
      : const ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'];

  static List<String> get weekdaysShort3 => isEnglish
      ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
      : const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

  static String weekdayShort3(int isoDay) {
    final idx = (isoDay - 1).clamp(0, 6);
    return weekdaysShort3[idx];
  }

  static String dayUnitShort() => isEnglish ? 'd' : 'g';

  static String translateTrigger(String raw) {
    if (!isEnglish) return raw;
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
      case 'Diğer':
        return 'Other';
      default:
        return raw;
    }
  }

  static String translateCategory(String raw) {
    if (!isEnglish) return raw;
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

  static String translateAddictionPreset(String raw) {
    if (!isEnglish) return raw;
    switch (raw) {
      case 'PMO':
        return 'PMO';
      case 'Sosyal Medya':
        return 'Social Media';
      case 'YouTube':
        return 'YouTube';
      case 'Sigara':
        return 'Smoking';
      case 'Kumar':
        return 'Gambling';
      case 'Oyun':
        return 'Gaming';
      case 'Şeker / Abur Cubur':
        return 'Sugar / Junk Food';
      case 'Hedefim':
        return 'My Goal';
      case 'Sayaç':
        return 'Counter';
      default:
        return raw;
    }
  }

  static String translateDomainPackName(String raw) {
    if (!isEnglish) return raw;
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

  static String translateSchedulePresetLabel(String raw) {
    if (!isEnglish) return raw;
    switch (raw) {
      case 'Ders Bloğu':
        return 'Study Block';
      case 'Gece Uykusu':
        return 'Night Sleep';
      case 'Sabah Odak':
        return 'Morning Focus';
      case 'Planlı Kilit':
        return 'Scheduled Lock';
      default:
        return raw;
    }
  }

  static String translateDefaultText(String raw) {
    if (!isEnglish) return raw;
    switch (raw) {
      case 'Anlık hazlar için geleceğimi ve özsaygımı satmayacağım. '
          'Zihnime, vaktime ve bedenime hakim olacağım.':
        return 'I will not trade my future and self-respect for instant gratification. '
            'I will master my mind, time, and body.';
      case 'Zihnimi geri kazanmak, özsaygımı ve geleceğimi korumak.':
        return 'To reclaim my mind, protect my self-respect, and secure my future.';
      case 'Sabah telefonu eline almadan yataktan kalk':
        return 'Get out of bed without touching your phone';
      case 'Antrenman / fiziksel egzersiz yap':
        return 'Do a workout / physical exercise';
      case 'En az 2 saat odaklanma bloğu':
        return 'At least 2 hours of deep focus';
      case 'Gece 23:30 sonrası telefonu odadan çıkar':
        return 'Keep the phone out of the room after 23:30';
      case 'Telefonu bırak ve hemen ayağa kalk.':
        return 'Put down the phone and stand up immediately.';
      case 'Yüzünü ve enseni soğuk suyla yıka.':
        return 'Splash cold water on your face and neck.';
      case 'Hemen 20 şınav veya 30 squat çek.':
        return 'Do 20 push-ups or 30 squats right now.';
      case 'Yalnız olduğun odadan hemen çık.':
        return 'Leave the room where you are alone immediately.';
      case 'Sabah Hatırlatması':
        return 'Morning Reminder';
      case 'Güne net başla':
        return 'Start the day clear';
      case 'Bugünkü hedeflerine ve bırakma sebebine kısaca göz at.':
        return 'Take a moment to review your goals and why you started.';
      case 'Akşam Kontrolü':
        return 'Evening Check-in';
      case 'Gün sonu kontrolü':
        return 'End-of-day check-in';
      case 'Bugünü takvime işleyip günlük görevlerini tamamla.':
        return 'Log today on the calendar and finish your daily tasks.';
      case 'Riskli Saat Uyarısı':
        return 'High-Risk Hour Alert';
      case 'Dikkatli saatler':
        return 'Stay alert';
      case 'Yalnız kalma, telefonu elinden bırak ve günü temiz kapat.':
        return 'Do not stay isolated, put the phone down, and close the day clean.';
      case 'Not girilmedi.':
        return 'No note entered.';
      default:
        return raw;
    }
  }

  static String translateMilestoneTitle(int days, String fallback) {
    if (!isEnglish) return fallback;
    switch (days) {
      case 0:
        return 'STARTER';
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
        return fallback;
    }
  }

  static String translateMilestoneSubtitle(int days, String fallback) {
    if (!isEnglish) return fallback;
    switch (days) {
      case 0:
        return 'Complete your first 24 hours.';
      case 1:
        return 'First 24 hours completed.';
      case 3:
        return 'First resistance threshold crossed.';
      case 7:
        return 'One full week in control.';
      case 14:
        return 'Urge loop is breaking down.';
      case 30:
        return 'New habit is locking in.';
      case 60:
        return 'Focus and energy are rising.';
      case 90:
        return '90-day clean streak achieved.';
      case 180:
        return 'Discipline is part of your life.';
      case 365:
        return 'One full year of unbroken control.';
      default:
        return fallback;
    }
  }

  static String translateDnsName(String raw) {
    if (!isEnglish) return raw;
    if (raw.contains('Cloudflare')) return 'Cloudflare Family (Recommended)';
    return raw;
  }

  static String translateDnsDescription(String host, String fallback) {
    if (!isEnglish) return fallback;
    switch (host) {
      case 'family.cloudflare-dns.com':
        return 'Blocks adult content and malware with very low latency.';
      case 'adult-filter-dns.cleanbrowsing.org':
        return 'Blocks adult sites, proxies, and unsafe search results.';
      case 'family.adguard-dns.com':
        return 'Blocks adult content, ads, and trackers in one address.';
      case 'doh.familyshield.opendns.com':
        return 'Reliable family protection for routers and desktops.';
      default:
        return fallback;
    }
  }
}
