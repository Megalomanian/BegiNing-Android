import 'dart:io';

class AuditFinding {
  AuditFinding({
    required this.file,
    required this.line,
    required this.column,
    required this.severity,
    required this.ruleId,
    required this.message,
  });

  final String file;
  final int line;
  final int column;
  final String severity; // 'error' | 'warning' | 'info'
  final String ruleId;
  final String message;

  String formatForVSCode() {
    return '$file:$line:$column: $severity [$ruleId]: $message';
  }
}

void main(List<String> args) {
  final root = Directory.current;
  final libDir = Directory('${root.path}${Platform.pathSeparator}lib');
  if (!libDir.existsSync()) {
    stderr.writeln('Run from flutter_app root directory (missing lib/).');
    exit(2);
  }

  final findings = <AuditFinding>[];
  _auditDartSources(root, libDir, findings);
  _auditAndroidManifest(root, findings);
  _auditNetworkSecurityConfig(root, findings);
  _auditGradleConfig(root, findings);

  for (final f in findings) {
    stdout.writeln(f.formatForVSCode());
  }

  final errors = findings.where((f) => f.severity == 'error').length;
  final warnings = findings.where((f) => f.severity == 'warning').length;
  final infos = findings.where((f) => f.severity == 'info').length;

  stdout.writeln(
    '\n[BegiNing Security Audit] Complete: $errors error(s), $warnings warning(s), $infos info(s).',
  );

  if (errors > 0 || warnings > 0) {
    exitCode = 1;
  }
}

String _relPath(Directory root, File file) {
  final rootPath = root.path.replaceAll('\\', '/');
  final filePath = file.path.replaceAll('\\', '/');
  if (filePath.startsWith('$rootPath/')) {
    return filePath.substring(rootPath.length + 1);
  }
  return filePath;
}

bool _isAllowSuppressed(String line, String ruleId) {
  return line.contains('// audit:allow $ruleId');
}

void _auditDartSources(
  Directory root,
  Directory libDir,
  List<AuditFinding> findings,
) {
  final httpPattern = RegExp(r'''['"]http://([^'"/\s]+)''');
  final logPattern = RegExp(r'\b(print|debugPrint)\s*\(');
  final sensitivePattern = RegExp(
    r'(password|passwd|pwd|portal_token|token|cookie|secret|captcha|authorization)',
    caseSensitive: false,
  );
  final insecurePrefPattern = RegExp(
    r'''prefs?\.(setString|getString)\s*\(\s*[^)]*(password|passwd|pwd|token|cookie|secret)''',
    caseSensitive: false,
  );
  final hardcodedSecretPattern = RegExp(
    r'''(X-Admin-Token|BEGIN\s+PRIVATE\s+KEY|-----BEGIN|admin_token|secret\.key)''',
    caseSensitive: false,
  );
  final tlsBypassPattern = RegExp(
    r'(badCertificateCallback|onBadCertificate)',
    caseSensitive: false,
  );

  final dartFiles =
      libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  for (final file in dartFiles) {
    final rel = _relPath(root, file);
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lineNo = i + 1;
      final trimmed = line.trim();
      if (trimmed.startsWith('//')) continue;

      final httpMatch = httpPattern.firstMatch(line);
      if (httpMatch != null && !_isAllowSuppressed(line, 'SEC-01')) {
        final host = (httpMatch.group(1) ?? '').split(':').first.toLowerCase();
        const localHosts = {'127.0.0.1', 'localhost', '10.0.2.2'};
        if (!localHosts.contains(host)) {
          findings.add(
            AuditFinding(
              file: rel,
              line: lineNo,
              column: httpMatch.start + 1,
              severity: 'error',
              ruleId: 'SEC-01',
              message:
                  'Cleartext HTTP URL detected ($host). Enforce HTTPS for remote endpoints.',
            ),
          );
        }
      }

      final logMatch = logPattern.firstMatch(line);
      if (logMatch != null && !_isAllowSuppressed(line, 'SEC-02')) {
        final isSensitive = sensitivePattern.hasMatch(line);
        findings.add(
          AuditFinding(
            file: rel,
            line: lineNo,
            column: logMatch.start + 1,
            severity: isSensitive ? 'error' : 'warning',
            ruleId: 'SEC-02',
            message: isSensitive
                ? 'Sensitive credential/token keyword referenced inside print/debugPrint log.'
                : 'Avoid print/debugPrint in production Dart code to prevent logcat leakage.',
          ),
        );
      }

      final prefMatch = insecurePrefPattern.firstMatch(line);
      if (prefMatch != null && !_isAllowSuppressed(line, 'SEC-03')) {
        findings.add(
          AuditFinding(
            file: rel,
            line: lineNo,
            column: prefMatch.start + 1,
            severity: 'error',
            ruleId: 'SEC-03',
            message: 'Do not store credentials or session tokens in SharedPreferences; use FlutterSecureStorage.',
          ),
        );
      }

      final secMatch = hardcodedSecretPattern.firstMatch(line);
      if (secMatch != null && !_isAllowSuppressed(line, 'SEC-04')) {
        findings.add(
          AuditFinding(
            file: rel,
            line: lineNo,
            column: secMatch.start + 1,
            severity: 'error',
            ruleId: 'SEC-04',
            message:
                'Potential hardcoded admin token or secret material detected.',
          ),
        );
      }

      final tlsMatch = tlsBypassPattern.firstMatch(line);
      if (tlsMatch != null && !_isAllowSuppressed(line, 'SEC-05')) {
        findings.add(
          AuditFinding(
            file: rel,
            line: lineNo,
            column: tlsMatch.start + 1,
            severity: 'error',
            ruleId: 'SEC-05',
            message: 'TLS certificate validation override detected; verify certificates strictly.',
          ),
        );
      }
    }
  }
}

void _auditAndroidManifest(Directory root, List<AuditFinding> findings) {
  final manifest = File(
    '${root.path}${Platform.pathSeparator}android${Platform.pathSeparator}app${Platform.pathSeparator}src${Platform.pathSeparator}main${Platform.pathSeparator}AndroidManifest.xml',
  );
  if (!manifest.existsSync()) {
    findings.add(
      AuditFinding(
        file: 'android/app/src/main/AndroidManifest.xml',
        line: 1,
        column: 1,
        severity: 'warning',
        ruleId: 'SEC-06',
        message: 'AndroidManifest.xml not found.',
      ),
    );
    return;
  }

  final rel = _relPath(root, manifest);
  final content = manifest.readAsStringSync();
  final lines = manifest.readAsLinesSync();

  if (!content.contains('android:allowBackup="false"')) {
    findings.add(
      AuditFinding(
        file: rel,
        line: 1,
        column: 1,
        severity: 'error',
        ruleId: 'SEC-06',
        message: 'Set android:allowBackup="false" to prevent ADB/cloud backup extraction of app data.',
      ),
    );
  }
  if (!content.contains('android:dataExtractionRules=')) {
    findings.add(
      AuditFinding(
        file: rel,
        line: 1,
        column: 1,
        severity: 'warning',
        ruleId: 'SEC-06',
        message: 'Set android:dataExtractionRules on Android 12+ to block cloud backup and device transfers.',
      ),
    );
  }
  if (!content.contains('android:usesCleartextTraffic="false"')) {
    findings.add(
      AuditFinding(
        file: rel,
        line: 1,
        column: 1,
        severity: 'error',
        ruleId: 'SEC-01',
        message: 'Set android:usesCleartextTraffic="false" in <application> for strict HTTPS.',
      ),
    );
  }
  if (!content.contains('android:networkSecurityConfig=')) {
    findings.add(
      AuditFinding(
        file: rel,
        line: 1,
        column: 1,
        severity: 'warning',
        ruleId: 'SEC-01',
        message: 'Configure android:networkSecurityConfig to explicitly restrict cleartext hosts.',
      ),
    );
  }

  const dangerousPerms = [
    'READ_EXTERNAL_STORAGE',
    'WRITE_EXTERNAL_STORAGE',
    'MANAGE_EXTERNAL_STORAGE',
    'ACCESS_FINE_LOCATION',
    'ACCESS_COARSE_LOCATION',
    'READ_CONTACTS',
    'CAMERA',
    'RECORD_AUDIO',
    'READ_PHONE_STATE',
  ];

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.contains('uses-permission')) {
      for (final perm in dangerousPerms) {
        if (line.contains(perm)) {
          findings.add(
            AuditFinding(
              file: rel,
              line: i + 1,
              column: 1,
              severity: 'warning',
              ruleId: 'SEC-06',
              message:
                  'Unnecessary sensitive Android permission requested: $perm',
            ),
          );
        }
      }
    }
  }
}

void _auditNetworkSecurityConfig(Directory root, List<AuditFinding> findings) {
  final nsc = File(
    '${root.path}${Platform.pathSeparator}android${Platform.pathSeparator}app${Platform.pathSeparator}src${Platform.pathSeparator}main${Platform.pathSeparator}res${Platform.pathSeparator}xml${Platform.pathSeparator}network_security_config.xml',
  );
  if (!nsc.existsSync()) {
    findings.add(
      AuditFinding(
        file: 'android/app/src/main/res/xml/network_security_config.xml',
        line: 1,
        column: 1,
        severity: 'warning',
        ruleId: 'SEC-01',
        message: 'Missing network_security_config.xml.',
      ),
    );
    return;
  }
  final rel = _relPath(root, nsc);
  final content = nsc.readAsStringSync();
  if (!content.contains('<base-config cleartextTrafficPermitted="false"')) {
    findings.add(
      AuditFinding(
        file: rel,
        line: 1,
        column: 1,
        severity: 'error',
        ruleId: 'SEC-01',
        message: 'base-config must set cleartextTrafficPermitted="false".',
      ),
    );
  }
}

void _auditGradleConfig(Directory root, List<AuditFinding> findings) {
  final gradleProps = File(
    '${root.path}${Platform.pathSeparator}android${Platform.pathSeparator}gradle.properties',
  );
  if (gradleProps.existsSync()) {
    final content = gradleProps.readAsStringSync();
    if (!content.contains('org.gradle.java.home')) {
      findings.add(
        AuditFinding(
          file: _relPath(root, gradleProps),
          line: 1,
          column: 1,
          severity: 'info',
          ruleId: 'SEC-06',
          message: 'Consider pinning org.gradle.java.home to JDK 17 for deterministic builds.',
        ),
      );
    }
  }
}
