import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config.dart';

class PortalStorage {
  PortalStorage({FlutterSecureStorage? secureStorage})
    : _secure = secureStorage ?? const FlutterSecureStorage();

  static const String _kSecureSessionKey = 'nxu_portal_session_v1';
  static const String _kServerUrlKey = 'nxu_server_url_v1';
  static const String _kLangKey = 'nxu_lang';
  static const String _kThemePrefKey = 'nxu_theme_pref';
  static const String _kLastSidKey = 'nxu_last_sid';
  static const String _kDashCacheKey = 'nxu_dashboard_cache_v4';
  static const String _kIgnoredUpdateKey = 'nxu_update_ignored_v1';

  final FlutterSecureStorage _secure;

  Future<String?> readPortalAuth() {
    return _secure.read(key: _kSecureSessionKey);
  }

  Future<void> writePortalAuth(String value) {
    return _secure.write(key: _kSecureSessionKey, value: value);
  }

  Future<void> deletePortalAuth() {
    return _secure.delete(key: _kSecureSessionKey);
  }

  Future<String> readServerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kServerUrlKey);
    if (raw == null || raw.trim().isEmpty) {
      return AppConfig.defaultServerUrl;
    }
    if (AppConfig.validateServerUrl(raw) != null) {
      return AppConfig.defaultServerUrl;
    }
    return AppConfig.normalizeServerUrl(raw);
  }

  Future<void> writeServerUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kServerUrlKey, AppConfig.normalizeServerUrl(url));
  }

  Future<String> readLang() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_kLangKey);
    return v == 'en' ? 'en' : 'zh';
  }

  Future<void> writeLang(String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLangKey, lang);
  }

  Future<String> readThemePref() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_kThemePrefKey);
    if (v == 'light' || v == 'dark' || v == 'system') {
      return v!;
    }
    return 'system';
  }

  Future<void> writeThemePref(String pref) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemePrefKey, pref);
  }

  Future<String> readLastStudentId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kLastSidKey) ?? '';
  }

  Future<void> writeLastStudentId(String sid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastSidKey, sid);
  }

  Future<Map<String, Object?>?> readCachedDashboard() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kDashCacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) return decoded;
      if (decoded is Map<Object?, Object?>) {
        return decoded.map((k, v) => MapEntry(k.toString(), v));
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  Future<void> writeCachedDashboard(Map<String, Object?> dash) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDashCacheKey, jsonEncode(dash));
  }

  Future<void> clearCachedDashboard() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kDashCacheKey);
  }

  Future<String> readElectiveTrack(String sid) async {
    if (sid.isEmpty) return '';
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('nxu_elective_track_$sid') ?? '';
  }

  Future<void> writeElectiveTrack(String sid, String track) async {
    if (sid.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nxu_elective_track_$sid', track);
  }

  Future<int> readElectiveMemo(String sid) async {
    if (sid.isEmpty) return 0;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('nxu_elective_memo_$sid') ?? 0;
  }

  Future<void> writeElectiveMemo(String sid, int memo) async {
    if (sid.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('nxu_elective_memo_$sid', memo);
  }

  Future<bool> hasSeenPromo(String promoId) async {
    if (promoId.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('nxu_promo_seen_$promoId') ?? false;
  }

  Future<void> markPromoSeen(String promoId) async {
    if (promoId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('nxu_promo_seen_$promoId', true);
  }

  Future<String> readIgnoredUpdateVersion() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kIgnoredUpdateKey) ?? '';
  }

  Future<void> writeIgnoredUpdateVersion(String versionKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kIgnoredUpdateKey, versionKey);
  }
}
