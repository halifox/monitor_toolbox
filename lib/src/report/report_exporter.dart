import '../domain/diagnostic_report.dart';

class ReportExporter {
  const ReportExporter();

  String json(DiagnosticReport report) => report.toJsonText();

  String text(DiagnosticReport report) => report.toText();

  String html(DiagnosticReport report) {
    final rows = report.checks
        .map(
          (check) =>
              '<tr><td>${_escape(check.level.name)}</td>'
              '<td>${_escape(check.title)}</td>'
              '<td>${_escape(check.message)}</td></tr>',
        )
        .join();
    return '<!doctype html><html><head><meta charset="utf-8">'
        '<title>Monitor Toolbox diagnostic report</title>'
        '<style>body{font-family:system-ui;margin:2rem}table{border-collapse:collapse}'
        'td,th{border:1px solid #ccc;padding:.5rem;text-align:left}</style></head>'
        '<body><h1>Monitor Toolbox diagnostic report</h1>'
        '<p>Device: ${_escape(report.toJson()['deviceId'].toString())}</p>'
        '<table><tr><th>Level</th><th>Check</th><th>Message</th></tr>$rows</table>'
        '</body></html>';
  }

  String _escape(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
