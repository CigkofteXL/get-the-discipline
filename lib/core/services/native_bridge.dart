import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum BackupFileSaveResult { saved, cancelled, error, unsupported }

class VpnStatus {
  const VpnStatus({required this.running, required this.blockedCount});

  final bool running;
  final int blockedCount;
}

class AppVersionInfo {
  const AppVersionInfo({
    required this.versionName,
    required this.versionCode,
  });

  final String versionName;
  final int versionCode;

  String get displayLabel => 'v$versionName+$versionCode';
}

class InstalledAppInfo {
  const InstalledAppInfo({required this.name, required this.packageName});

  final String name;
  final String packageName;
}

class StrictModeStatus {
  const StrictModeStatus({
    required this.enabled,
    required this.manualEnabled,
    required this.scheduleActive,
    required this.activeScheduleLabel,
    required this.activeScheduleUntil,
    required this.cooldownMinutes,
    required this.unlockAtMillis,
    required this.remainingUnlockSeconds,
    required this.blockSettings,
    required this.blockedPackages,
    required this.blockedEvents,
    required this.deviceAdminActive,
    required this.accessibilityActive,
  });

  const StrictModeStatus.initial()
      : enabled = false,
        manualEnabled = false,
        scheduleActive = false,
        activeScheduleLabel = '',
        activeScheduleUntil = '',
        cooldownMinutes = 720,
        unlockAtMillis = 0,
        remainingUnlockSeconds = 0,
        blockSettings = true,
        blockedPackages = const [],
        blockedEvents = 0,
        deviceAdminActive = false,
        accessibilityActive = false;

  final bool enabled;
  final bool manualEnabled;
  final bool scheduleActive;
  final String activeScheduleLabel;
  final String activeScheduleUntil;
  final int cooldownMinutes;
  final int unlockAtMillis;
  final int remainingUnlockSeconds;
  final bool blockSettings;
  final List<String> blockedPackages;
  final int blockedEvents;
  final bool deviceAdminActive;
  final bool accessibilityActive;

  bool get isUnlockCountdownActive => manualEnabled && unlockAtMillis > 0;
  bool get hasAnyPermission => deviceAdminActive || accessibilityActive;
  bool get hasAllPermissions => deviceAdminActive && accessibilityActive;

  StrictModeStatus copyWith({
    bool? enabled,
    bool? manualEnabled,
    bool? scheduleActive,
    String? activeScheduleLabel,
    String? activeScheduleUntil,
    int? cooldownMinutes,
    int? unlockAtMillis,
    int? remainingUnlockSeconds,
    bool? blockSettings,
    List<String>? blockedPackages,
    int? blockedEvents,
    bool? deviceAdminActive,
    bool? accessibilityActive,
  }) {
    return StrictModeStatus(
      enabled: enabled ?? this.enabled,
      manualEnabled: manualEnabled ?? this.manualEnabled,
      scheduleActive: scheduleActive ?? this.scheduleActive,
      activeScheduleLabel: activeScheduleLabel ?? this.activeScheduleLabel,
      activeScheduleUntil: activeScheduleUntil ?? this.activeScheduleUntil,
      cooldownMinutes: cooldownMinutes ?? this.cooldownMinutes,
      unlockAtMillis: unlockAtMillis ?? this.unlockAtMillis,
      remainingUnlockSeconds:
          remainingUnlockSeconds ?? this.remainingUnlockSeconds,
      blockSettings: blockSettings ?? this.blockSettings,
      blockedPackages: blockedPackages ?? this.blockedPackages,
      blockedEvents: blockedEvents ?? this.blockedEvents,
      deviceAdminActive: deviceAdminActive ?? this.deviceAdminActive,
      accessibilityActive: accessibilityActive ?? this.accessibilityActive,
    );
  }
}

class NativeBridge {
  static const MethodChannel _channel = MethodChannel('gtd/native');

  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  void setOpenPanicHandler(VoidCallback? onOpenPanic) {
    if (!isSupported) return;
    if (onOpenPanic == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'openPanic') {
        onOpenPanic();
      }
    });
  }

  Future<bool> _invokeBool(String method, [Map<String, dynamic>? args]) async {
    if (!isSupported) return false;
    try {
      final result = await _channel.invokeMethod<bool>(method, args);
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> setLanguageCode(String code) async {
    await _invokeBool('setLanguageCode', {'code': code});
  }

  Future<BackupFileSaveResult> saveBackupFile({
    required String fileName,
    required String content,
  }) async {
    if (!isSupported) return BackupFileSaveResult.unsupported;
    try {
      final status = await _channel.invokeMethod<String>('saveBackupFile', {
        'fileName': fileName,
        'content': content,
      });
      switch (status) {
        case 'saved':
          return BackupFileSaveResult.saved;
        case 'cancelled':
          return BackupFileSaveResult.cancelled;
        default:
          return BackupFileSaveResult.error;
      }
    } on PlatformException {
      return BackupFileSaveResult.error;
    } on MissingPluginException {
      return BackupFileSaveResult.unsupported;
    }
  }

  /// Opens Android's file picker and returns UTF-8 content, or null if cancelled.
  Future<String?> openBackupFile() async {
    if (!isSupported) return null;
    try {
      return await _channel.invokeMethod<String>('openBackupFile');
    } on PlatformException {
      return '';
    } on MissingPluginException {
      return null;
    }
  }

  Future<bool> consumePendingPanicLaunch() =>
      _invokeBool('consumePendingPanicLaunch');

  Future<bool> requestAddPanicTile() => _invokeBool('requestAddPanicTile');

  Future<bool> startVpn(List<String> domains) =>
      _invokeBool('startVpn', {'domains': domains});

  Future<bool> stopVpn() => _invokeBool('stopVpn');

  Future<void> updateBlockedDomains(List<String> domains) async {
    await _invokeBool('updateBlockedDomains', {'domains': domains});
  }

  Future<VpnStatus> getVpnStatus() async {
    if (!isSupported) {
      return const VpnStatus(running: false, blockedCount: 0);
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getVpnStatus',
      );
      if (raw == null) {
        return const VpnStatus(running: false, blockedCount: 0);
      }
      return VpnStatus(
        running: raw['running'] as bool? ?? false,
        blockedCount: (raw['blockedCount'] as num?)?.toInt() ?? 0,
      );
    } on PlatformException {
      return const VpnStatus(running: false, blockedCount: 0);
    } on MissingPluginException {
      return const VpnStatus(running: false, blockedCount: 0);
    }
  }

  Future<bool> openVpnSettings() => _invokeBool('openVpnSettings');

  Future<bool> openExternalUrl(String url) =>
      _invokeBool('openExternalUrl', {'url': url});

  Future<AppVersionInfo> getAppVersion() async {
    const fallback = AppVersionInfo(versionName: '1.5.0', versionCode: 10);
    if (!isSupported) return fallback;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getAppVersion',
      );
      if (raw == null) return fallback;
      final name = (raw['versionName'] as String? ?? '').trim();
      final code = (raw['versionCode'] as num?)?.toInt() ?? 10;
      return AppVersionInfo(
        versionName: name.isEmpty ? '1.5.0' : name,
        versionCode: code,
      );
    } on PlatformException {
      return fallback;
    } on MissingPluginException {
      return fallback;
    }
  }

  Future<bool> hasNotificationPermission() =>
      _invokeBool('hasNotificationPermission');

  Future<bool> requestNotificationPermission() =>
      _invokeBool('requestNotificationPermission');

  Future<void> syncReminders(List<Map<String, dynamic>> payload) async {
    await _invokeBool('syncReminders', {
      'remindersJson': jsonEncode(payload),
    });
  }

  Future<bool> sendTestNotification({
    required String title,
    required String body,
  }) =>
      _invokeBool('sendTestNotification', {
        'title': title,
        'body': body,
      });

  Future<void> scheduleFocusNotification({
    required int delaySeconds,
    required int minutes,
  }) async {
    await _invokeBool('scheduleFocusNotification', {
      'delaySeconds': delaySeconds,
      'minutes': minutes,
    });
  }

  Future<void> cancelFocusNotification() async {
    await _invokeBool('cancelFocusNotification');
  }

  // ==================== BATTERY OPTIMIZATION ====================
  Future<bool> isIgnoringBatteryOptimizations() =>
      _invokeBool('isIgnoringBatteryOptimizations');

  Future<bool> requestIgnoreBatteryOptimizations() =>
      _invokeBool('requestIgnoreBatteryOptimizations');

  // ==================== STRICT MODE ====================
  Future<StrictModeStatus> getStrictModeStatus() async {
    if (!isSupported) return const StrictModeStatus.initial();
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getStrictModeStatus',
      );
      if (raw == null) return const StrictModeStatus.initial();
      final rawPackages = raw['blockedPackages'] as List<dynamic>? ?? const [];
      final enabled = raw['enabled'] as bool? ?? false;
      final scheduleActive =
          (raw['scheduleActive'] ?? raw['scheduledActive']) as bool? ?? false;
      final activeLabel = (raw['activeScheduleLabel'] ??
          raw['activeScheduleName']) as String? ??
          '';
      final activeUntil = (raw['activeScheduleUntil'] ??
          raw['activeScheduleEndLabel']) as String? ??
          '';
      return StrictModeStatus(
        enabled: enabled,
        manualEnabled: raw['manualEnabled'] as bool? ?? enabled,
        scheduleActive: scheduleActive,
        activeScheduleLabel: activeLabel,
        activeScheduleUntil: activeUntil,
        cooldownMinutes: (raw['cooldownMinutes'] as num?)?.toInt() ?? 720,
        unlockAtMillis: (raw['unlockAtMillis'] as num?)?.toInt() ?? 0,
        remainingUnlockSeconds:
            (raw['remainingUnlockSeconds'] as num?)?.toInt() ?? 0,
        blockSettings: raw['blockSettings'] as bool? ?? true,
        blockedPackages: rawPackages.map((e) => e.toString()).toList(),
        blockedEvents: (raw['blockedEvents'] as num?)?.toInt() ?? 0,
        deviceAdminActive: raw['deviceAdminActive'] as bool? ?? false,
        accessibilityActive: raw['accessibilityActive'] as bool? ?? false,
      );
    } on PlatformException {
      return const StrictModeStatus.initial();
    } on MissingPluginException {
      return const StrictModeStatus.initial();
    }
  }

  Future<bool> syncStrictSchedules(List<Map<String, dynamic>> payload) =>
      _invokeBool('syncStrictSchedules', {
        'schedulesJson': jsonEncode(payload),
      });

  Future<bool> requestDeviceAdmin() => _invokeBool('requestDeviceAdmin');

  Future<bool> removeDeviceAdmin() => _invokeBool('removeDeviceAdmin');

  Future<bool> openDeviceAdminSettings() =>
      _invokeBool('openDeviceAdminSettings');

  Future<bool> openAccessibilitySettings() =>
      _invokeBool('openAccessibilitySettings');

  Future<bool> openAppDetailsSettings() =>
      _invokeBool('openAppDetailsSettings');

  Future<bool> enableStrictMode() => _invokeBool('enableStrictMode');

  Future<bool> requestStrictUnlock() => _invokeBool('requestStrictUnlock');

  Future<bool> cancelStrictUnlock() => _invokeBool('cancelStrictUnlock');

  Future<bool> setStrictCooldown(int minutes) =>
      _invokeBool('setStrictCooldown', {'minutes': minutes});

  Future<bool> setStrictBlockSettings(bool block) =>
      _invokeBool('setStrictBlockSettings', {'block': block});

  Future<bool> addBlockedPackage(String packageName) =>
      _invokeBool('addBlockedPackage', {'package': packageName});

  Future<bool> removeBlockedPackage(String packageName) =>
      _invokeBool('removeBlockedPackage', {'package': packageName});

  Future<List<InstalledAppInfo>> getInstalledApps() async {
    if (!isSupported) return const [];
    try {
      final raw = await _channel.invokeListMethod<dynamic>('getInstalledApps');
      if (raw == null) return const [];
      final list = <InstalledAppInfo>[];
      for (final item in raw) {
        if (item is Map) {
          final name = item['name']?.toString() ?? '';
          final pkg = item['package']?.toString() ?? '';
          if (pkg.isNotEmpty) {
            list.add(
              InstalledAppInfo(
                name: name.isNotEmpty ? name : pkg,
                packageName: pkg,
              ),
            );
          }
        }
      }
      return list;
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }
}
