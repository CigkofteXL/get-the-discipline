import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/gtd_models.dart';

class LocalStorage {
  static const String _storageKey = 'gtd_snapshot_v1';

  Future<GtdSnapshot> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) {
        return GtdSnapshot.initial();
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return GtdSnapshot.fromJson(decoded);
      }
      return GtdSnapshot.initial();
    } catch (_) {
      return GtdSnapshot.initial();
    }
  }

  Future<void> save(GtdSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(snapshot.toJson()));
  }
}
