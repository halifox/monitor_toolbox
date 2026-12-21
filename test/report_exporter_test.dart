import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/domain/diagnostic_report.dart';
import 'package:monitor_toolbox/src/report/report_exporter.dart';

void main() {
  test('exports JSON, text and HTML reports', () {
    final report = DiagnosticReport(
      deviceId: 'display-1',
      createdAt: DateTime.utc(2026),
      checks: const [
        DiagnosticCheck(
          id: 'ddc',
          title: 'DDC/CI',
          level: DiagnosticLevel.warning,
          message: 'Unavailable',
        ),
      ],
    );
    const exporter = ReportExporter();
    expect(exporter.json(report), contains('DDC/CI'));
    expect(exporter.text(report), contains('[WARNING]'));
    expect(exporter.html(report), contains('<table>'));
    expect(exporter.html(report), contains('display-1'));
  });
}
