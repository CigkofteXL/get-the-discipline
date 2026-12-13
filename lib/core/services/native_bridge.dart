import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class VpnStatus {
  const VpnStatus({required this.running, required this.blockedCount});

  final bool running;
  final int blockedCount;
}

class NativeBridge {
  static const MethodChannel _channel = MethodChannel('gtd/native');

  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> startVpn(List<String> domains) async {
    if (!isSupported) return false;
    try {
      final result = await _channel.invokeMethod<bool>('startVpn', {
        'domains': domains,
      });
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> stopVpn() async {
    if (!isSupported) return false;
    try {
      final result = await _channel.invokeMethod<bool>('stopVpn');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> updateBlockedDomains(List<String> domains) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('updateBlockedDomains', {
        'domains': domains,
      });
    } on PlatformException {
      // Ignore on unsupported states
    } on MissingPluginException {
      // Ignore in tests or desktop
    }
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

  Future<bool> hasNotificationPermission() async {
    if (!isSupported) return false;
    try {
      final result =
          await _channel.invokeMethod<bool>('hasNotificationPermission');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> requestNotificationPermission() async {
    if (!isSupported) return false;
    try {
      final result =
          await _channel.invokeMethod<bool>('requestNotificationPermission');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> syncReminders(List<Map<String, dynamic>> payload) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('syncReminders', {
        'remindersJson': jsonEncode(payload),
      });
    } on PlatformException {
      // Ignore on unsupported states
    } on MissingPluginException {
      // Ignore in tests or desktop
    }
  }

  Future<bool> sendTestNotification({
    required String title,
    required String body,
  }) async {
    if (!isSupported) return false;
    try {
      final result = await _channel.invokeMethod<bool>('sendTestNotification', {
        'title': title,
        'body': body,
      });
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
