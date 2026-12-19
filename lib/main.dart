import 'package:flutter/services.dart';

import 'src/widgets/workspace.dart';

import 'package:fluent_ui/fluent_ui.dart';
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
      ref.invalidate(monitorTimingProvider);
      ref.invalidate(monitorEdidProvider);
      ref.invalidate(logicalMonitorNameProvider);
      ref.invalidate(draftProvider);
      ref.invalidate(busyProvider);
      ref.invalidate(historyProvider);
      ref.invalidate(statusProvider);
      ref.invalidate(showMissingProvider);
      ref.invalidate(physicalMonitorsProvider);
      ref.invalidate(logicalMonitorsProvider);
    }

    final scanButton = Button(
      onPressed: scan,
      child: Text(t('重新扫描显示器', 'Rescan displays')),
    );
    Widget empty(String title) => ScaffoldPage(
      content: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            spacing: 16,
            children: [
              Text(title),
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
      final edid = ref.watch(monitorEdidProvider(logical)).value;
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
            final typography = FluentTheme.of(context).typography;

            final device = selected.id.physical;
            void refresh() {
              if (device == null) return;
              ref.invalidate(monitorCapabilitiesProvider(device));
              ref.invalidate(monitorTimingProvider(device));
              ref.invalidate(monitorEdidProvider(selected.id.logical));
              ref.invalidate(logicalMonitorNameProvider(selected.id.logical));
              ref.invalidate(statusProvider(device));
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
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n.monitorListTitle,
                              style: typography.subtitle,
                            ),
                            const SizedBox(height: 8),
                            Expanded(
                              child: Focus(
                                focusNode: listFocus,
                                child: ListView(
                                  key: const ValueKey('monitor-list'),
                                  children: [
                                    for (final entry in entries)
                                      ListTile.selectable(
                                        key: ValueKey(
                                          'monitor-list-item-${entry.id.logical}-${entry.id.physical}',
                                        ),
                                        leading: const Icon(FluentIcons.screen),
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
                                        onPressed: () {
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
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    12,
                                    16,
                                    8,
                                  ),
                                  child: Row(
                                    children: [
                                      if (!wide)
                                        Padding(
                                          padding:
                                              const EdgeInsetsDirectional.only(
                                                end: 8,
                                              ),
                                          child: Tooltip(
                                            message: FluentLocalizations.of(
                                              context,
                                            ).backButtonTooltip,
                                            child: IconButton(
                                              key: const ValueKey(
                                                'monitor-back',
                                              ),
                                              icon: const Icon(
                                                FluentIcons.back,
                                              ),
                                              onPressed: () =>
                                                  narrowDetail.value = false,
                                            ),
                                          ),
                                        ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              selected.name,
                                              style: typography.title,
                                            ),
                                            Text(
                                              selected.subtitle,
                                              style: typography.caption,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (device != null) ...[
                                        Tooltip(
                                          message: t(
                                            '识别显示器',
                                            'Identify display',
                                          ),
                                          child: IconButton(
                                            icon: const Icon(
                                              FluentIcons.screen,
                                            ),
                                            onPressed: () async {
                                              final state = ref.read(
                                                statusProvider(device).notifier,
                                              );
                                              final shared =
                                                  entries
                                                      .where(
                                                        (e) =>
                                                            e.id.logical ==
                                                            selected.id.logical,
                                                      )
                                                      .length >
                                                  1;
                                              final label = shared
                                                  ? t(
                                                      '仅能识别逻辑屏幕',
                                                      'Logical display only',
                                                    )
                                                  : '${selected.subtitle.split(" · ").first}  ${selected.name}';
                                              state.state = label;
                                              try {
                                                await const MethodChannel(
                                                  'monitor_toolbox/identity',
                                                ).invokeMethod<void>(
                                                  'identify',
                                                  [selected.id.logical, label],
                                                );
                                              } catch (e) {
                                                if (state.mounted) {
                                                  state.state = e.toString();
                                                }
                                              }
                                            },
                                          ),
                                        ),
                                        Tooltip(
                                          message: t('刷新 · F5', 'Refresh · F5'),
                                          child: IconButton(
                                            icon: const Icon(
                                              FluentIcons.refresh,
                                            ),
                                            onPressed: refresh,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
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
                  if (wide)
                    Positioned(
                      left: listWidth,
                      top: 0,
                      bottom: 0,
                      child: const Divider(direction: Axis.vertical),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
