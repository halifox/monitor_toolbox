import 'dart:convert';

enum DiagnosticLevel { pass, warning, failure }

class DiagnosticCheck {
  const DiagnosticCheck({
    required this.id,
    required this.title,
    required this.level,
    required this.message,
    this.details,
  });

  final String id;
  final String title;
  final DiagnosticLevel level;
  final String message;
  final String? details;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'level': level.name,
    'message': message,
    if (details != null) 'details': details,
  };
}

class DiagnosticReport {
  const DiagnosticReport({
    required this.deviceId,
    required this.createdAt,
    required this.checks,
    this.includeSensitiveData = false,
  });

  final String deviceId;
  final DateTime createdAt;
  final List<DiagnosticCheck> checks;
  final bool includeSensitiveData;

  Map<String, Object?> toJson() => {
    'deviceId': includeSensitiveData ? deviceId : _redact(deviceId),
    'createdAt': createdAt.toUtc().toIso8601String(),
    'checks': [for (final check in checks) check.toJson()],
  };

  String toJsonText() => const JsonEncoder.withIndent('  ').convert(toJson());

  String toText() => [
    'Monitor Toolbox diagnostic report',
    'Device: ${toJson()['deviceId']}',
    'Created: ${createdAt.toUtc().toIso8601String()}',
    '',
    for (final check in checks)
      '[${check.level.name.toUpperCase()}] ${check.title}: ${check.message}',
  ].join('\n');

  static String _redact(String value) => value.length <= 4
      ? 'hidden'
      : '${value.substring(0, 2)}…${value.substring(value.length - 2)}';
}
