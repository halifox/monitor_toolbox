import 'package:fluent_ui/fluent_ui.dart';
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/src/providers.dart';
import 'package:monitor_toolbox/src/widgets/monitor_page.dart';

import 'l10n/app_localizations.dart';

void main() {
  runApp(const ProviderScope(child: MonitorToolboxApp()));
}

class MonitorToolboxApp extends HookConsumerWidget {
  const MonitorToolboxApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FluentApp(
      debugShowCheckedModeBanner: false,
      title: 'monitor_toolbox',
      theme: FluentThemeData(
        brightness: Brightness.dark,
        accentColor: Colors.blue,
        visualDensity: VisualDensity.compact,
        fontFamily: 'Segoe UI',
      ),
      localizationsDelegates: const [AppLocalizations.delegate],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const HomePage(),
    );
  }
}

class HomePage extends HookConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final selectedIndex = useState(0);
    final logicalMonitors = ref.watch(logicalMonitorsProvider);
    final items = <NavigationPaneItem>[];
    var pageCount = 0;
    for (final hMonitor in logicalMonitors) {
      final paneItems = <NavigationPaneItem>[];
      final List<int> physicalHandles;
      try {
        physicalHandles = ref.watch(physicalMonitorsProvider(hMonitor));
      } catch (_) {
        pageCount++;
        items.add(
          PaneItem(
            icon: const Icon(Icons.monitor),
            title: Text(l10n.unknownMonitor),
            body: ScaffoldPage(content: Center(child: Text(l10n.unavailable))),
          ),
        );
        continue;
      }
      pageCount += physicalHandles.length;
      for (final physicalHandle in physicalHandles) {
        final edidInfo = ref.watch(monitorEdidProvider(hMonitor));
        final monitorName =
            edidInfo.value?.manufacturerName ?? l10n.unknownMonitor;
        paneItems.add(
          PaneItem(
            icon: const Icon(Icons.monitor),
            title: Text(monitorName),
            body: MonitorPage(physicalHandle, hMonitor),
          ),
        );
      }
      if (paneItems.length > 1) {
        String logicalMonitorName;
        try {
          logicalMonitorName = ref.watch(logicalMonitorNameProvider(hMonitor));
        } catch (_) {
          logicalMonitorName = l10n.unknownMonitor;
        }
        items.add(
          PaneItemExpander(
            initiallyExpanded: true,
            icon: null,
            title: Text(logicalMonitorName),
            items: paneItems,
          ),
        );
      } else {
        items.addAll(paneItems);
      }
    }

    if (items.isEmpty) {
      return ScaffoldPage(content: Center(child: Text(l10n.noMonitorsFound)));
    }

    return NavigationView(
      pane: NavigationPane(
        selected: selectedIndex.value.clamp(0, pageCount - 1),
        onChanged: (index) => selectedIndex.value = index,
        items: items,
      ),
    );
  }
}
