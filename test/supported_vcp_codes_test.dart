import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/l10n/app_localizations.dart';
import 'package:monitor_toolbox/src/api/capabilities_info.dart';
import 'package:monitor_toolbox/src/widgets/control_tiles.dart';

void main() {
  Future<void> showCodes(
    WidgetTester tester,
    AsyncValue<CapabilitiesInfo> capabilities,
  ) => tester.pumpWidget(
    M3EMaterialApp(
      data: M3EThemeData.light(),
      localizationsDelegates: const [AppLocalizations.delegate],
      home: Scaffold(body: SupportedVcpCodesTile(capabilities)),
    ),
  );

  testWidgets('lists the codes reported by the monitor in numerical order', (
    tester,
  ) async {
    await showCodes(
      tester,
      AsyncData(CapabilitiesInfo.parse('(vcp(DF 60(12 11) 04 10 10))')),
    );
    await tester.pumpAndSettle();

    expect(find.text('0x04, 0x10, 0x60, 0xDF'), findsOneWidget);
  });

  testWidgets('distinguishes an empty capabilities list from a failed read', (
    tester,
  ) async {
    await showCodes(tester, AsyncData(CapabilitiesInfo.parse('(vcp())')));
    await tester.pumpAndSettle();
    expect(find.text('No data available'), findsOneWidget);

    await showCodes(
      tester,
      AsyncError(StateError('read failed'), StackTrace.empty),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unavailable'), findsOneWidget);
  });
}
