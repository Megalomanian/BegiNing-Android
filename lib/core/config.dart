class AppConfig {
  AppConfig._();

  /// Keep in sync with `version:` in `pubspec.yaml` (verified by unit test).
  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.1.0',
  );
  static const int appBuildNumber = int.fromEnvironment(
    'APP_BUILD_NUMBER',
    defaultValue: 2,
  );

  static const String defaultServerUrl = 'https://course.20051004.xyz';
  static const String defaultApkDownloadPath = '/download/BegiNing-android.apk';
  static const String fallbackReleasesUrl =
      'https://github.com/Megalomanian/BegiNing-Android/releases/latest';

  /// Optional MIIT APP ICP filing number (e.g. `宁ICP备XXXXXXXX号-1A`).
  /// Set via `--dart-define=ICP_FILING_NO=...` or edit defaultValue after approval.
  static const String icpFilingNumber = String.fromEnvironment(
    'ICP_FILING_NO',
    defaultValue: '',
  );
  static const String miitBeianUrl = 'https://beian.miit.gov.cn/';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration syncTimeout = Duration(seconds: 75);

  /// Resolves a server-provided relative path (`/download/...`) or HTTPS URL.
  /// Rejects protocol-relative (`//...`), javascript:, and non-loopback HTTP URLs.
  static Uri? resolveSafeExternalUri(String rawUrl, String serverBaseUrl) {
    final s = rawUrl.trim();
    if (s.isEmpty) return null;
    if (s.startsWith('/') && !s.startsWith('//')) {
      final combined = Uri.tryParse('${normalizeServerUrl(serverBaseUrl)}$s');
      if (combined == null) return null;
      return validateServerUrl('${combined.scheme}://${combined.authority}') ==
              null
          ? combined
          : null;
    }
    final parsed = Uri.tryParse(s);
    if (parsed == null || parsed.host.isEmpty) return null;
    final scheme = parsed.scheme.toLowerCase();
    if (scheme == 'https') return parsed;
    if (scheme == 'http') {
      const devHosts = {'127.0.0.1', 'localhost', '10.0.2.2'};
      if (devHosts.contains(parsed.host.toLowerCase())) {
        return parsed;
      }
    }
    return null;
  }

  /// Validates a user-entered backend URL.
  /// Remote hosts must use HTTPS; cleartext HTTP is only allowed for loopback/emulator dev hosts.
  static String? validateServerUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Server URL cannot be empty';
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return 'Invalid URL format';
    }
    if (uri.scheme == 'https') {
      return null;
    }
    if (uri.scheme == 'http') {
      const devHosts = {'10.0.2.2', '127.0.0.1', 'localhost'};
      if (devHosts.contains(uri.host.toLowerCase())) {
        return null;
      }
      return 'Remote server must use HTTPS';
    }
    return 'Unsupported URL scheme (use https://)';
  }

  static String normalizeServerUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return defaultServerUrl;
    return trimmed.replaceAll(RegExp(r'/+$'), '');
  }
}
