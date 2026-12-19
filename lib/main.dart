import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:flutter/services.dart';

import 'src/widgets/workspace.dart';

import 'package:material_ui/material_ui.dart';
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
    return M3EMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'monitor_toolbox',
      data: M3EThemeData.light(),
      autoTheming: true,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: HomePage()),
    );
  }
}

typedef _MonitorId = ({int logical, int? physical});
typedef _MonitorEntry = ({_MonitorId id, String name, String subtitle});

class HomePage extends HookConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final selectedId = useState<_MonitorId?>(null);
    final narrowDetail = useState(false);
    final selectedSection = useState(0);
    final generation = useState(0);
    final t = context.tr;
    final listFocus = useFocusNode();
    final pageFocus = useFocusNode();
    final bodyFocus = useFocusNode();
    void scan() {
      selectedId.value = null;
      narrowDetail.value = false;
      selectedSection.value = 0;
      generation.value++;
      // Stop queued mutations before letting Windows recycle physical handles.
      ref.read(displaySessionProvider).end();
      ref.invalidate(saveMonitorSettingsProvider);
      ref.invalidate(featureValueProvider);
      ref.invalidate(monitorCapabilitiesProvider);
      ref.invalidate(displayModeProvider);
      ref.invalidate(monitorTimingProvider);
      ref.invalidate(monitorEdidProvider);
      ref.invalidate(logicalMonitorNameProvider);
      ref.invalidate(draftProvider);
      ref.invalidate(busyProvider);
      ref.invalidate(feedbackProvider);
      ref.invalidate(historyProvider);
      ref.invalidate(statusProvider);
      ref.invalidate(showMissingProvider);
      ref.invalidate(physicalMonitorsProvider);
      ref.invalidate(logicalMonitorsProvider);
    }

    final scanButton = M3EButton.tonal(
      icon: const Icon(Icons.sync),
      onPressed: scan,
      label: Text(t('重新扫描显示器', 'Rescan displays')),
    );
    Widget empty(String title) => Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          spacing: 16,
          children: [
            const Icon(Icons.desktop_access_disabled_outlined, size: 56),
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            Text(
              t(
                '请检查连接和 Windows 显示设置。',
                'Check the connection and Windows display settings.',
              ),
            ),
            scanButton,
          ],
        ),
      ),
    );
    final List<int> logicalMonitors;
    try {
      logicalMonitors = ref.watch(logicalMonitorsProvider);
    } catch (e) {
      return empty('${t("枚举失败", "Enumeration failed")} · $e');
    }
    final entries = <_MonitorEntry>[];
    for (final logical in logicalMonitors) {
      final List<int> physicalHandles;
      try {
        physicalHandles = ref.watch(physicalMonitorsProvider(logical));
      } catch (_) {
        entries.add((
          id: (logical: logical, physical: null),
          name: l10n.unknownMonitor,
          subtitle: l10n.unavailable,
        ));
        continue;
      }
      if (physicalHandles.isEmpty) continue;
      final edidState = ref.watch(monitorEdidProvider(logical));
      final edid = edidState.value;
      final String name;
      if (edid != null) {
        name = edid.displayName ?? edid.manufacturerName;
      } else {
        String fallback;
        try {
          fallback = ref.watch(logicalMonitorNameProvider(logical));
        } catch (_) {
          fallback = l10n.unknownMonitor;
        }
        name = fallback;
      }
      for (final physical in physicalHandles) {
        entries.add((
          id: (logical: logical, physical: physical),
          name: name,
          subtitle: [
            '#${entries.length + 1}',
            if (edid == null)
              edidState.isLoading ? 'EDID…' : t('EDID 未匹配', 'EDID unavailable'),
            if (edid != null) edid.productCode,
            if (edid != null) edid.serialNumber,
          ].join(' · '),
        ));
      }
    }

    if (entries.isEmpty) {
      return empty(l10n.noMonitorsFound);
    }

    final selectedEntry = entries
        .where((entry) => entry.id == selectedId.value)
        .firstOrNull;
    final fallback =
        entries.where((entry) => entry.id.physical != null).firstOrNull ??
        entries.first;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;
        return HookBuilder(
          builder: (context) {
            // Keep both panes at fixed element positions when changing width.
            final selected = selectedEntry ?? fallback;
            useEffect(() {
              if (wide) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!context.mounted) return;
                  if (selectedId.value == null || selectedEntry == null) {
                    selectedId.value = selected.id;
                  }
                  narrowDetail.value = true;
                });
              }
              return null;
            }, [wide, selected.id]);
            final showDetail =
                wide || (narrowDetail.value && selectedEntry != null);
            final listWidth = wide ? 248.0 : constraints.maxWidth;
            final typography = Theme.of(context).textTheme;

            final device = selected.id.physical;
            void refresh() {
              if (device == null) return;
              ref.invalidate(monitorCapabilitiesProvider(device));
              ref.invalidate(displayModeProvider(selected.id.logical));
              ref.invalidate(monitorTimingProvider(device));
              ref.invalidate(monitorEdidProvider(selected.id.logical));
              ref.invalidate(logicalMonitorNameProvider(selected.id.logical));
              ref.invalidate(statusProvider(device));
              for (int code = 0; code <= 255; code++) {
                final feedback = feedbackProvider((device, code));
                if (ref.read(feedback.exists)) ref.invalidate(feedback);
              }
            }

            void cycle(int delta) {
              final nodes = [
                if (wide || !showDetail) listFocus,
                if (showDetail && device != null) ...[pageFocus, bodyFocus],
              ];
              if (nodes.isEmpty) return;
              final index = nodes.indexWhere((n) => n.hasFocus);
              final next = nodes[(index + delta) % nodes.length];
              next.requestFocus();
              next.nextFocus();
            }

            return CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.f5): showDetail
                    ? refresh
                    : scan,
                const SingleActivator(LogicalKeyboardKey.f6): () => cycle(1),
                const SingleActivator(LogicalKeyboardKey.f6, shift: true): () =>
                    cycle(-1),
                if (!wide && showDetail)
                  const SingleActivator(
                    LogicalKeyboardKey.arrowLeft,
                    alt: true,
                  ): () =>
                      narrowDetail.value = false,
                if (showDetail)
                  for (int i = 0; i < 5; i++)
                    SingleActivator(
                      [
                        LogicalKeyboardKey.digit1,
                        LogicalKeyboardKey.digit2,
                        LogicalKeyboardKey.digit3,
                        LogicalKeyboardKey.digit4,
                        LogicalKeyboardKey.digit5,
                      ][i],
                      control: true,
                    ): () =>
                        selectedSection.value = i * 10,
              },
              child: Focus(
                autofocus: true,
                child: Stack(
                  key: ValueKey(generation.value),
                  children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: listWidth,
                      child: Visibility(
                        visible: wide || !showDetail,
                        maintainState: true,
                        child: Material(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerLow,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 24, 12, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  l10n.monitorListTitle,
                                  style: typography.titleLarge,
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: Focus(
                                    focusNode: listFocus,
                                    child: ListView(
                                      key: const ValueKey('monitor-list'),
                                      children: [
                                        for (final entry in entries)
                                          ListTile(
                                            shape: const StadiumBorder(),
                                            selectedTileColor: Theme.of(context)
                                                .colorScheme
                                                .secondaryContainer,
                                            key: ValueKey(
                                              'monitor-list-item-${entry.id.logical}-${entry.id.physical}',
                                            ),
                                            leading: const Icon(
                                              Icons.desktop_windows_outlined,
                                            ),
                                            title: Text(
                                              entry.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            subtitle: Text(
                                              entry.subtitle,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            selected:
                                                selected.id == entry.id &&
                                                showDetail,
                                            onTap: () {
                                              selectedId.value = entry.id;
                                              narrowDetail.value = true;
                                            },
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                scanButton,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: wide ? listWidth : 0,
                      top: 0,
                      bottom: 0,
                      right: 0,
                      child: Visibility(
                        visible: showDetail,
                        maintainState: true,
                        child: (selectedEntry != null || showDetail)
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _DeviceHeader(
                                    entry: selected,
                                    shared:
                                        entries
                                            .where(
                                              (e) =>
                                                  e.id.logical ==
                                                  selected.id.logical,
                                            )
                                            .length >
                                        1,
                                    refresh: refresh,
                                    back: wide
                                        ? null
                                        : () => narrowDetail.value = false,
                                    go: (index) =>
                                        selectedSection.value = index,
                                  ),
                                  Expanded(
                                    key: ValueKey(selected.id),
                                    child: selected.id.physical == null
                                        ? Center(child: Text(l10n.unavailable))
                                        : Target(
                                            '${selected.name} · ${selected.subtitle}',
                                            child: MonitorPage(
                                              selected.id.physical!,
                                              selected.id.logical,
                                              pageFocus: pageFocus,
                                              bodyFocus: bodyFocus,
                                              initialSection:
                                                  selectedSection.value,
                                              onSectionChanged: (index) =>
                                                  selectedSection.value = index,
                                            ),
                                          ),
                                  ),
                                ],
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _DeviceHeader extends ConsumerWidget {
  const _DeviceHeader({
    required this.entry,
    required this.shared,
    required this.refresh,
    required this.back,
    required this.go,
  });
  final _MonitorEntry entry;
  final bool shared;
  final VoidCallback refresh;
  final VoidCallback? back;
  final ValueChanged<int> go;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tr;
    final handle = entry.id.physical;
    final caps = handle == null
        ? null
        : ref.watch(monitorCapabilitiesProvider(handle)).value;
    final version = caps?.mccsVersion;
    final subtitle = [
      entry.subtitle,
      if (version != null && version.isNotEmpty) 'MCCS $version',
    ].join(' · ');
    final target = '${entry.name} · $subtitle';
    Future<void> identify() async {
      if (handle == null) return;
      final state = ref.read(statusProvider(handle).notifier);
      final label = shared
          ? t('仅能识别逻辑屏幕', 'Logical display only')
          : '${entry.subtitle.split(" · ").first}  ${entry.name}';
      state.state = label;
      try {
        await const MethodChannel('monitor_toolbox/identity')
            .invokeMethod<void>('identify', [entry.id.logical, label]);
      } catch (e) {
        if (state.mounted) state.state = e.toString();
      }
    }

    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 510;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 16, 10),
          child: Row(
            spacing: 6,
            children: [
              if (back != null)
                Tooltip(
                  message: MaterialLocalizations.of(context).backButtonTooltip,
                  child: IconButton(
                    key: const ValueKey('monitor-back'),
                    icon: const Icon(Icons.arrow_back),
                    onPressed: back,
                  ),
                ),
              Expanded(
                child: Tooltip(
                  message: target,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        subtitle,
                        maxLines: compact ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              if (handle != null) ...[
                if (!compact)
                  M3EButton.tonal(
                    onPressed: identify,
                    icon: const Icon(Icons.screen_search_desktop_outlined),
                    label: Text(t('识别', 'Identify')),
                  ),
                Tooltip(
                  message: t('刷新 · F5', 'Refresh · F5'),
                  child: IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: refresh,
                  ),
                ),
                Tooltip(
                  message: t('设备操作', 'Display actions'),
                  child: PopupMenuButton<int>(
                    key: const ValueKey('display-actions'),
                    icon: const Icon(Icons.more_horiz),
                    itemBuilder: (_) => [
                      if (compact)
                        PopupMenuItem<int>(
                          onTap: identify,
                          child: Text(t('识别显示器', 'Identify display')),
                        ),
                      PopupMenuItem<int>(
                        onTap: () async {
                          final state = ref.read(
                            statusProvider(handle).notifier,
                          );
                          final ok = t('已复制设备标识', 'Display ID copied');
                          await Clipboard.setData(ClipboardData(text: target));
                          if (state.mounted) state.state = ok;
                        },
                        child: Text(t('复制设备标识', 'Copy display ID')),
                      ),
                      PopupMenuItem<int>(
                        onTap: () => go(21),
                        child: Text(t('设备与电源设置', 'Device and power settings')),
                      ),
                      PopupMenuItem<int>(
                        onTap: () => go(22),
                        child: Text(t('存储与恢复', 'Save and restore')),
                      ),
                      PopupMenuItem<int>(
                        onTap: () => go(31),
                        child: Text(t('协议数据', 'Protocol data')),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
