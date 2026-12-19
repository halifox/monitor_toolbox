import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/l10n/app_localizations.dart';
import 'package:monitor_toolbox/src/providers.dart';
import 'package:monitor_toolbox/src/widgets/control_tiles.dart';

void main() {
  Widget app(Future<MonitorTiming> Function(int) readTiming) => ProviderScope(
    overrides: [
      monitorTimingProvider.overrideWith((ref, handle) => readTiming(handle)),
    ],
    child: const FluentApp(
      localizationsDelegates: [AppLocalizations.delegate],
      home: ScaffoldPage(content: CurrentTimingTile(42)),
    ),
  );

  testWidgets('renders fetched frequencies in Hertz and the raw status byte', (
    tester,
  ) async {
    final pending = Completer<MonitorTiming>();
    await tester.pumpWidget(
      app((handle) {
        expect(handle, 42);
        return pending.future;
      }),
    );
    await tester.pump();
    expect(find.byType(ProgressBar), findsOneWidget);

    pending.complete((horizontalHz: 67500, verticalHz: 60, status: 0x0A));
    await tester.pumpAndSettle();
    expect(
      find.text('Horizontal 67500 Hz · Vertical 60 Hz · Status 0x0A'),
      findsOneWidget,
    );
  });

  testWidgets('reports unavailable timing without hiding other diagnostics', (
    tester,
  ) async {
    await tester.pumpWidget(
      app((_) async => throw UnsupportedError('no timing reply')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unavailable'), findsOneWidget);
  });
}
