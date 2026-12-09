import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// 휴대폰 로컬 영구 저장소 (shared_preferences)
/// 앱의 "주 데이터베이스" 역할 — 서버 없이도 모든 데이터가 영구 보존된다.
class LocalStore {
  static const _dataKey = 'meetbooks_v3_data';
  static const _settingsKey = 'meetbooks_v3_settings';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  Map<String, dynamic>? _read(String key) {
    final raw = _prefs?.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final v = jsonDecode(raw);
      if (v is Map) return Map<String, dynamic>.from(v);
    } catch (_) {}
    return null;
  }

  Map<String, dynamic>? readData() => _read(_dataKey);
  Map<String, dynamic>? readSettings() => _read(_settingsKey);

  Future<void> writeData(Map<String, dynamic> data) async {
    await _prefs?.setString(_dataKey, jsonEncode(data));
  }

  Future<void> writeSettings(Map<String, dynamic> data) async {
    await _prefs?.setString(_settingsKey, jsonEncode(data));
  }
}
