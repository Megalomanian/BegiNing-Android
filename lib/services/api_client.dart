import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../core/config.dart';
import '../models/portal_models.dart';

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.messageEn,
    this.statusCode,
    this.errorType,
  });

  final String message;
  final String? messageEn;
  final int? statusCode;
  final String? errorType;

  @override
  String toString() => message;
}

class CaptchaChallenge {
  const CaptchaChallenge({required this.challengeId, required this.imageBytes});

  final String challengeId;
  final Uint8List imageBytes;
}

class LoginResult {
  const LoginResult({
    required this.attachedShared,
    required this.portalAuth,
    required this.studentId,
    required this.studentName,
  });

  final bool attachedShared;
  final String portalAuth;
  final String studentId;
  final String studentName;
}

class PortalApiClient {
  PortalApiClient({required String baseUrl, http.Client? httpClient})
    : _baseUrl = AppConfig.normalizeServerUrl(baseUrl),
      _client = httpClient ?? http.Client();

  String _baseUrl;
  final http.Client _client;

  String get baseUrl => _baseUrl;

  void updateBaseUrl(String nextUrl) {
    _baseUrl = AppConfig.normalizeServerUrl(nextUrl);
  }

  void dispose() {
    _client.close();
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final parsed = Uri.parse('$_baseUrl$cleanPath');
    if (query == null || query.isEmpty) return parsed;
    return parsed.replace(queryParameters: query);
  }

  Map<String, String> _headers(String? portalAuth, {bool jsonBody = false}) {
    final map = <String, String>{'Accept': 'application/json'};
    if (jsonBody) {
      map['Content-Type'] = 'application/json; charset=utf-8';
    }
    if (portalAuth != null && portalAuth.isNotEmpty) {
      map['X-Portal-Token'] = portalAuth;
    }
    return map;
  }

  Map<String, Object?> _decodeMap(String body) {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, Object?>) return decoded;
    if (decoded is Map<Object?, Object?>) {
      return decoded.map((k, v) => MapEntry(k.toString(), v));
    }
    return const {};
  }

  Future<bool> checkHealth() async {
    final resp = await _client
        .get(_uri('/api/health'))
        .timeout(AppConfig.connectTimeout);
    if (resp.statusCode != 200) return false;
    final map = _decodeMap(resp.body);
    return map['ok'] == true;
  }

  /// Queries `GET /api/app/version` for the latest Android release metadata.
  /// Returns `null` when the backend has not enabled this endpoint (HTTP 404/204).
  Future<AppUpdateInfo?> fetchAppUpdate({
    required String currentVersion,
    required int currentBuild,
  }) async {
    final resp = await _client
        .get(
          _uri('/api/app/version', {
            'platform': 'android',
            'version': currentVersion,
            'build': '$currentBuild',
          }),
          headers: const <String, String>{'Accept': 'application/json'},
        )
        .timeout(AppConfig.connectTimeout);
    if (resp.statusCode == 404 || resp.statusCode == 204) {
      return null;
    }
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw ApiException(
        message: 'Update check failed (HTTP ${resp.statusCode})',
        statusCode: resp.statusCode,
      );
    }
    final map = _decodeMap(resp.body);
    if (map['ok'] == false) {
      final detail = map['detail']?.toString();
      if (detail != null && detail.isNotEmpty) {
        throw ApiException(message: detail, statusCode: resp.statusCode);
      }
      return null;
    }
    final nested = map['update'] ?? map['app_update'];
    final target = nested is Map<Object?, Object?>
        ? nested.map((k, v) => MapEntry(k.toString(), v))
        : map;
    final parsed = AppUpdateInfo.fromJson(target);
    return parsed.isValid ? parsed : null;
  }

  Future<bool> precheckFastAttach(String studentId) async {
    final sid = studentId.trim();
    if (sid.length < 5) return false;
    final resp = await _client
        .get(_uri('/api/auth/precheck', {'student_id': sid}))
        .timeout(AppConfig.connectTimeout);
    if (resp.statusCode != 200) return false;
    final map = _decodeMap(resp.body);
    return map['can_fast_attach'] == true;
  }

  Future<CaptchaChallenge> fetchCaptcha() async {
    final resp = await _client
        .get(_uri('/api/auth/captcha'))
        .timeout(AppConfig.connectTimeout);
    final map = _decodeMap(resp.body);
    if (resp.statusCode != 200 || map['ok'] != true) {
      final detail = map['detail']?.toString() ?? 'HTTP ${resp.statusCode}';
      throw ApiException(message: detail, statusCode: resp.statusCode);
    }
    final cid = map['challenge_id']?.toString() ?? '';
    final dataUrl = map['image']?.toString() ?? '';
    final commaIdx = dataUrl.indexOf(',');
    if (cid.isEmpty || commaIdx < 0) {
      throw const ApiException(message: 'Invalid captcha response from server');
    }
    final b64 = dataUrl.substring(commaIdx + 1).trim();
    return CaptchaChallenge(challengeId: cid, imageBytes: base64Decode(b64));
  }

  Future<LoginResult> login({
    required String challengeId,
    required String username,
    required String password,
    required String captcha,
    String? existingAuth,
  }) async {
    final payload = <String, Object?>{
      'challenge_id': challengeId,
      'username': username.trim(),
      'password': password,
      'captcha': captcha.trim(),
      'defer_sync': true,
    };
    final resp = await _client
        .post(
          _uri('/api/auth/login'),
          headers: _headers(existingAuth, jsonBody: true),
          body: jsonEncode(payload),
        )
        .timeout(AppConfig.connectTimeout);

    final map = _decodeMap(resp.body);
    if (resp.statusCode < 200 || resp.statusCode >= 300 || map['ok'] != true) {
      throw ApiException(
        message:
            map['message']?.toString() ??
            map['detail']?.toString() ??
            'Login failed (HTTP ${resp.statusCode})',
        messageEn: map['message_en']?.toString(),
        statusCode: resp.statusCode,
        errorType: map['error_type']?.toString(),
      );
    }
    return LoginResult(
      attachedShared: map['attached_shared'] == true,
      portalAuth: map['portal_token']?.toString() ?? '',
      studentId: map['student_id']?.toString() ?? username.trim(),
      studentName: map['student_name']?.toString() ?? '',
    );
  }

  Future<DashboardData> fetchDashboard(String portalAuth) async {
    final resp = await _client
        .get(_uri('/api/dashboard'), headers: _headers(portalAuth))
        .timeout(AppConfig.connectTimeout);
    if (resp.statusCode == 401) {
      throw const ApiException(
        message: 'Session expired',
        statusCode: 401,
        errorType: 'unauthorized',
      );
    }
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw ApiException(
        message: 'Failed to load dashboard (HTTP ${resp.statusCode})',
        statusCode: resp.statusCode,
      );
    }
    return DashboardData.fromJson(_decodeMap(resp.body));
  }

  Stream<SyncProgressEvent> syncStream({
    required String portalAuth,
    bool force = true,
  }) async* {
    final req = http.Request(
      'POST',
      _uri('/api/sync/stream', {'force': force ? 'true' : 'false'}),
    );
    req.headers.addAll(_headers(portalAuth));

    final streamed = await _client.send(req).timeout(AppConfig.syncTimeout);
    if (streamed.statusCode == 401 || streamed.statusCode == 409) {
      throw ApiException(
        message: streamed.statusCode == 409
            ? 'UPSTREAM_EXPIRED'
            : 'UNAUTHORIZED',
        statusCode: streamed.statusCode,
      );
    }
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw ApiException(
        message: 'Sync failed (HTTP ${streamed.statusCode})',
        statusCode: streamed.statusCode,
      );
    }

    final lines = streamed.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    await for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith(':')) continue;
      if (!line.startsWith('data:')) continue;
      final jsonPart = line.substring(5).trim();
      if (jsonPart.isEmpty) continue;
      final evt = SyncProgressEvent.fromJson(_decodeMap(jsonPart));
      if (evt.type == 'error') {
        throw ApiException(
          message: evt.detail ?? 'Sync failed',
          statusCode: evt.code ?? 502,
        );
      }
      yield evt;
    }
  }

  Future<DashboardData> syncFallback(
    String portalAuth, {
    bool force = true,
  }) async {
    final resp = await _client
        .post(
          _uri('/api/sync', {'force': force ? 'true' : 'false'}),
          headers: _headers(portalAuth),
        )
        .timeout(AppConfig.syncTimeout);
    if (resp.statusCode == 401 || resp.statusCode == 409) {
      throw ApiException(
        message: resp.statusCode == 409 ? 'UPSTREAM_EXPIRED' : 'UNAUTHORIZED',
        statusCode: resp.statusCode,
      );
    }
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw ApiException(
        message: 'Sync failed (HTTP ${resp.statusCode})',
        statusCode: resp.statusCode,
      );
    }
    return DashboardData.fromJson(_decodeMap(resp.body));
  }

  Future<TimetableData> fetchSemesterTimetable({
    required String portalAuth,
    required String semesterId,
  }) async {
    final encodedSem = Uri.encodeComponent(semesterId);
    final resp = await _client
        .get(_uri('/api/timetable/$encodedSem'), headers: _headers(portalAuth))
        .timeout(AppConfig.connectTimeout);
    if (resp.statusCode == 401) {
      throw const ApiException(message: 'UNAUTHORIZED', statusCode: 401);
    }
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw ApiException(
        message: 'Failed to load timetable (HTTP ${resp.statusCode})',
        statusCode: resp.statusCode,
      );
    }
    final map = _decodeMap(resp.body);
    final ttRaw = map['timetable'];
    if (ttRaw is Map<String, Object?>) {
      return TimetableData.fromJson(ttRaw);
    }
    if (ttRaw is Map<Object?, Object?>) {
      return TimetableData.fromJson(
        ttRaw.map((k, v) => MapEntry(k.toString(), v)),
      );
    }
    return TimetableData(
      semesterId: semesterId,
      week1Monday: '',
      currentWeek: 1,
      totalWeeks: 18,
      courses: const [],
    );
  }

  Future<List<GradeDetailItem>> fetchGradeDetail({
    required String portalAuth,
    required String gradeId,
  }) async {
    final encodedId = Uri.encodeComponent(gradeId);
    final resp = await _client
        .get(
          _uri('/api/grades/detail/$encodedId'),
          headers: _headers(portalAuth),
        )
        .timeout(AppConfig.connectTimeout);
    if (resp.statusCode == 409 || resp.statusCode == 401) {
      throw ApiException(
        message: resp.statusCode == 409 ? 'UPSTREAM_EXPIRED' : 'UNAUTHORIZED',
        statusCode: resp.statusCode,
      );
    }
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw ApiException(
        message: 'Failed to load grade details (HTTP ${resp.statusCode})',
        statusCode: resp.statusCode,
      );
    }
    final map = _decodeMap(resp.body);
    final rawDetails = map['details'];
    if (rawDetails is List<Object?>) {
      return rawDetails
          .whereType<Map<Object?, Object?>>()
          .map(
            (e) => GradeDetailItem.fromJson(
              e.map((k, v) => MapEntry(k.toString(), v)),
            ),
          )
          .toList();
    }
    return const [];
  }

  Future<void> logout(String portalAuth) async {
    try {
      await _client
          .post(_uri('/api/auth/logout'), headers: _headers(portalAuth))
          .timeout(const Duration(seconds: 6));
    } on TimeoutException {
      // Best-effort server revocation
    } on http.ClientException {
      // Best-effort server revocation
    }
  }
}
