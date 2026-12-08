class AppConfig {
  AppConfig._();

  static const String defaultServerUrl = 'https://course.20051004.xyz';
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration syncTimeout = Duration(seconds: 75);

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
