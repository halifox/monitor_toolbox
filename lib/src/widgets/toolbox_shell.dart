import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:monitor_toolbox/l10n/app_localizations.dart';

import 'monitor_page.dart';
import 'settings_page.dart';
import 'workspace.dart';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../backend/display_backend.dart';
import '../api/vcp_feature.dart';
import '../domain/diagnostic_report.dart' as report;
import '../domain/display_profile.dart';
import '../diagnostics/diagnostic_runner.dart';
import '../providers.dart';
import '../providers/profile_providers.dart';
import '../report/report_exporter.dart';
import 'screen_test_view.dart';

typedef _MonitorId = ({int logical, int? physical});
typedef _MonitorEntry = ({_MonitorId id, String name, String subtitle});

class ToolboxShell extends HookConsumerWidget {
  const ToolboxShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final selectedId = useState<_MonitorId?>(null);
    final narrowDetail = useState(false);
    final settings = useState(false);
    final generation = useState(0);
    final diagnosticGeneration = useRef(0);
    final backend = ref.watch(displayBackendProvider);
    final t = context.tr;

    void scan() {
      diagnosticGeneration.value++;
      selectedId.value = null;
      narrowDetail.value = false;

      generation.value++;
      // Stop queued mutations before letting Windows recycle physical handles.
      ref.read(displaySessionProvider).end();
      ref.invalidate(saveMonitorSettingsProvider);
      ref.invalidate(featureValueProvider);
      ref.invalidate(tableVcpProvider);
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
      ref.invalidate(monitorPageStorageProvider);

      ref.invalidate(physicalMonitorsProvider);
      ref.invalidate(logicalMonitorsProvider);
    }

    useEffect(() {
      const channel = MethodChannel('monitor_toolbox/displays');
      Timer? debounce;
      channel.setMethodCallHandler((call) async {
        if (call.method == 'changed') {
          diagnosticGeneration.value++;
          debounce?.cancel();
          debounce = Timer(const Duration(milliseconds: 350), scan);
        }
      });
      return () {
        debounce?.cancel();
        channel.setMethodCallHandler(null);
      };
    }, const []);
    final scanLabel = t('重新扫描显示器', 'Rescan displays');
    final settingsLabel = t('设置', 'Settings');
    Widget empty(String title) => Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          spacing: 16,
          children: [
            const Icon(WindowsIcons.devices, size: 56),
            Text(title, style: FluentTheme.of(context).typography.subtitle),
            Text(
              t(
                '请检查连接和 Windows 显示设置。',
                'Check the connection and Windows display settings.',
              ),
            ),
            FilledButton(onPressed: scan, child: Text(scanLabel)),
            HyperlinkButton(
              onPressed: () => settings.value = true,
              child: Text(t('设置', 'Settings')),
            ),
          ],
        ),
      ),
    );
    final List<int> logicalMonitors;
    try {
      logicalMonitors = ref.watch(logicalMonitorsProvider);
    } catch (e) {
      return ScaffoldPage(
        content: settings.value
            ? SettingsPage(back: () => settings.value = false)
            : empty('${t("枚举失败", "Enumeration failed")} · $e'),
      );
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
      return ScaffoldPage(
        content: settings.value
            ? SettingsPage(back: () => settings.value = false)
            : empty(l10n.noMonitorsFound),
      );
    }

    final selectedEntry = entries
        .where((entry) => entry.id == selectedId.value)
        .firstOrNull;
    final fallback =
        entries.where((entry) => entry.id.physical != null).firstOrNull ??
        entries.first;

    final selected = selectedEntry ?? fallback;
    final device = selected.id.physical;
    void refresh() {
      if (device == null) return;
      diagnosticGeneration.value++;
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;
        final showDetail = wide || narrowDetail.value || settings.value;
        void back() {
          settings.value = false;
          narrowDetail.value = false;
        }

        void choose(_MonitorEntry entry) {
          HapticFeedback.lightImpact();
          selectedId.value = entry.id;
          settings.value = false;
          narrowDetail.value = true;
        }

        void open(Widget child) =>
            Navigator.of(context).push(FluentPageRoute(builder: (_) => child));
        Widget deviceName(_MonitorEntry entry) => Text(
          entry.id.physical == null ? l10n.unavailable : entry.name,
          key: ValueKey(
            'monitor-list-item-${entry.id.logical}-${entry.id.physical}',
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        );
        String number(_MonitorEntry entry) => '#${entries.indexOf(entry) + 1}';
        String description(_MonitorEntry entry) => [
          number(entry),
          if (entry.id.logical == logicalMonitors.first) t('主显示器', 'Primary'),
        ].join(' · ');
        final appTitle = Text(
          'Monitor Toolbox',
          style: FluentTheme.of(context).typography.bodyStrong,
        );
        Widget deviceList() => ScaffoldPage(
          header: PageHeader(title: appTitle),
          content: ListView(
            key: const ValueKey('monitor-list'),
            children: [
              for (final entry in entries)
                ListTile(
                  leading: const WindowsIcon(WindowsIcons.pc1),
                  title: deviceName(entry),
                  subtitle: Text(description(entry)),
                  onPressed: () => choose(entry),
                ),
              const Divider(),
              ListTile(
                leading: const WindowsIcon(WindowsIcons.sync),
                title: Text(scanLabel),
                onPressed: scan,
              ),
              ListTile(
                leading: const WindowsIcon(WindowsIcons.settings),
                title: Text(settingsLabel),
                onPressed: () => settings.value = true,
              ),
            ],
          ),
        );
        final active = ref.read(displaySessionProvider).capture();
        final header = _DeviceHeader(
          entry: selected,
          shared:
              entries.where((e) => e.id.logical == selected.id.logical).length >
              1,
          refresh: refresh,
          back: wide ? null : back,
          tools: [
            MenuFlyoutItem(
              onPressed: () => open(const ScreenTestView()),
              text: Text(t('屏幕测试', 'Screen tests')),
            ),
            MenuFlyoutItem(
              onPressed: () {
                if (!context.mounted || !active()) return;
                final values = <int, int>{};
                if (device != null) {
                  final version = ref
                      .read(monitorCapabilitiesProvider(device))
                      .value
                      ?.mccsVersion;
                  for (var code = 0; code <= 255; code++) {
                    final key = featureValueProvider((
                      handle: device,
                      code: code,
                    ));
                    if (!ref.read(key.exists) ||
                        vcpAccess(code, version: version) !=
                            VcpAccess.readWrite) {
                      continue;
                    }
                    final reading = ref.read(key);
                    if (reading is AsyncData) {
                      values[code] = reading.requireValue.currentValue;
                    }
                  }
                }
                open(
                  ScaffoldPage(
                    header: PageHeader(leading: backButton(context)),
                    content: Padding(
                      padding: const EdgeInsets.all(20),
                      child: _ProfilesPage(selected.name, values),
                    ),
                  ),
                );
              },
              text: Text(t('配置文件', 'Profiles')),
            ),
            if (device != null)
              MenuFlyoutItem(
                onPressed: () {
                  if (!context.mounted || !active()) return;
                  final revision = diagnosticGeneration.value;
                  bool isCurrent() =>
                      context.mounted && diagnosticGeneration.value == revision;
                  final display = DisplayDevice(
                    id: '$device',
                    name: selected.name,
                    logicalHandle: selected.id.logical,
                    physicalHandle: device,
                    connection: DisplayConnectionState.connected,
                    backend: backend.kind,
                  );
                  final diagnostic = DiagnosticRunner(backend)
                      .run(display, isCurrent: isCurrent);
                  open(
                    ScaffoldPage(
                      header: PageHeader(leading: backButton(context)),
                      content: Padding(
                        padding: const EdgeInsets.all(20),
                        child: _DiagnosticPage(diagnostic: diagnostic),
                      ),
                    ),
                  );
                },
                text: Text(t('诊断报告', 'Diagnostic report')),
              ),
          ],
        );
        final detail = KeyedSubtree(
          key: ValueKey(generation.value),
          child: settings.value
              ? SettingsPage(back: wide ? null : back)
              : device == null
              ? Column(children: [header, Text(l10n.unavailable)])
              : Target(
                  '${selected.name} · ${selected.subtitle}',
                  key: ValueKey(selected.id),
                  child: MonitorPage(
                    device,
                    selected.id.logical,
                    toolbar: header,
                    onRefresh: refresh,
                  ),
                ),
        );
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.f5): showDetail
                ? refresh
                : scan,
            if (!wide && showDetail)
              const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true):
                  back,
            const SingleActivator(
              LogicalKeyboardKey.comma,
              control: true,
            ): () =>
                settings.value = true,
          },
          child: Focus(
            autofocus: !showDetail || settings.value,
            child: wide
                ? NavigationView(
                    pane: NavigationPane(
                      displayMode: PaneDisplayMode.expanded,
                      size: const NavigationPaneSize(
                        openWidth: 232,
                        headerHeight: 56,
                      ),
                      toggleButton: null,
                      header: Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: appTitle,
                        ),
                      ),
                      selected: settings.value
                          ? entries.length
                          : entries.indexOf(selected),
                      onChanged: (index) {
                        if (index == entries.length) {
                          settings.value = true;
                        } else {
                          choose(entries[index]);
                        }
                      },
                      items: [
                        for (final entry in entries)
                          PaneItem(
                            icon: const WindowsIcon(WindowsIcons.pc1),
                            title: deviceName(entry),
                            tooltip: '${entry.name} · ${description(entry)}',
                            trailing: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 82),
                              child: Text(
                                description(entry),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: FluentTheme.of(context)
                                    .typography
                                    .caption,
                              ),
                            ),
                            body: entry.id == selected.id && !settings.value
                                ? detail
                                : const SizedBox.shrink(),
                          ),
                      ],
                      footerItems: [
                        PaneItemAction(
                          icon: const WindowsIcon(WindowsIcons.sync),
                          title: Text(scanLabel),
                          onTap: scan,
                        ),
                        PaneItem(
                          icon: const WindowsIcon(WindowsIcons.settings),
                          title: Text(settingsLabel),
                          body: settings.value
                              ? detail
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  )
                : showDetail
                ? detail
                : deviceList(),
          ),
        );
      },
    );
  }
}

Widget backButton(BuildContext context) => Tooltip(
  message: context.tr('返回', 'Back'),
  child: IconButton(
    icon: const WindowsIcon(WindowsIcons.back),
    onPressed: () => Navigator.of(context).pop(),
  ),
);

class _DeviceHeader extends ConsumerWidget {
  const _DeviceHeader({
    required this.entry,
    required this.shared,

    required this.refresh,
    required this.back,
    required this.tools,
  });
  final _MonitorEntry entry;
  final bool shared;

  final VoidCallback refresh;
  final VoidCallback? back;
  final List<MenuFlyoutItemBase> tools;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tr;
    final handle = entry.id.physical;
    final caps = handle == null
        ? null
        : ref.watch(monitorCapabilitiesProvider(handle)).value;
    final version = caps?.mccsVersion;
    final mode = ref.watch(displayModeProvider(entry.id.logical)).value;
    final subtitle = [
      if (mode != null) '${mode.width} × ${mode.height} · ${mode.hz} Hz',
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
        final minimal = box.maxWidth < 390;
        final theme = FluentTheme.of(context);
        return Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: theme.resources.dividerStrokeColorDefault,
              ),
            ),
          ),
          child: Row(
            spacing: 4,
            children: [
              if (back != null)
                Tooltip(
                  message: t('返回', 'Back'),
                  child: IconButton(
                    key: const ValueKey('monitor-back'),
                    icon: const WindowsIcon(WindowsIcons.back),
                    onPressed: back,
                  ),
                ),
              Expanded(
                child: Tooltip(
                  message: target,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          entry.name,
                          maxLines: compact ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.subtitle,
                        ),
                      ),
                      Text(
                        compact && mode != null
                            ? '${mode.width} × ${mode.height} · ${mode.hz} Hz'
                            : subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption?.copyWith(
                          color: theme.resources.textFillColorSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (handle != null) ...[
                if (!compact)
                  Button(onPressed: identify, child: Text(t('识别', 'Identify'))),
                if (!minimal)
                  Tooltip(
                    message: t('刷新 · F5', 'Refresh · F5'),
                    child: IconButton(
                      icon: const Icon(WindowsIcons.refresh),
                      onPressed: refresh,
                    ),
                  ),
                Tooltip(
                  message: t('设备操作', 'Display actions'),
                  child: DropDownButton(
                    key: const ValueKey('display-actions'),
                    buttonBuilder: (_, open) => IconButton(
                      icon: const WindowsIcon(WindowsIcons.more),
                      onPressed: open,
                    ),
                    items: [
                      if (minimal)
                        MenuFlyoutItem(
                          onPressed: refresh,
                          text: Text(t('刷新 · F5', 'Refresh · F5')),
                        ),
                      if (compact)
                        MenuFlyoutItem(
                          onPressed: identify,
                          text: Text(t('识别显示器', 'Identify display')),
                        ),
                      MenuFlyoutItem(
                        onPressed: () async {
                          final state = ref.read(
                            statusProvider(handle).notifier,
                          );
                          final ok = t('已复制设备标识', 'Display ID copied');
                          await Clipboard.setData(ClipboardData(text: target));
                          if (state.mounted) state.state = ok;
                        },
                        text: Text(t('复制设备标识', 'Copy display ID')),
                      ),
                      ...tools,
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

class _DiagnosticPage extends StatelessWidget {
  const _DiagnosticPage({required this.diagnostic});
  final Future<report.DiagnosticReport> diagnostic;
  @override
  Widget build(BuildContext context) {
    final exporter = const ReportExporter();
    return SingleChildScrollView(
      child: FutureBuilder<report.DiagnosticReport>(
        future: diagnostic,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Text('${snapshot.error}');
          if (!snapshot.hasData) {
            return const Center(child: ProgressRing());
          }
          final diagnostic = snapshot.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('诊断报告', 'Diagnostics'),
                style: FluentTheme.of(context).typography.title,
              ),
              const SizedBox(height: 16),
              Text(diagnostic.toText()),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Clipboard.setData(
                  ClipboardData(text: exporter.json(diagnostic)),
                ),

                child: Text(context.tr('复制 JSON 报告', 'Copy JSON report')),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ProfilesPage extends ConsumerWidget {
  const _ProfilesPage(this.displayName, this.values);
  final String displayName;
  final Map<int, int> values;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(profilesProvider);
    final t = context.tr;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t('配置文件', 'Profiles'),
          style: FluentTheme.of(context).typography.title,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: values.isEmpty
              ? null
              : () => ref
                    .read(profilesProvider.notifier)
                    .saveProfile(
                      DisplayProfile(
                        id: 'profile-${DateTime.now().microsecondsSinceEpoch}',
                        name: displayName,
                        version: 1,
                        features: values,
                      ),
                    ),

          child: Text(t('保存已读取的设置', 'Save last read settings')),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: profiles.when(
            loading: () => const Center(child: ProgressRing()),
            error: (error, _) =>
                Text('${t("配置文件存储失败", "Profile storage failed")} · $error'),
            data: (items) => ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return ListTile(
                  title: Text(item.name),
                  subtitle: Text(
                    '${item.features.length} ${t("项控制", "controls")} · ${item.mode}',
                  ),
                  trailing: IconButton(
                    icon: Tooltip(
                      message: t('删除配置文件', 'Delete profile'),
                      child: const WindowsIcon(WindowsIcons.delete),
                    ),
                    onPressed: () => ref
                        .read(profilesProvider.notifier)
                        .deleteProfile(item.id),
                  ),
                  onPressed: () => ref
                      .read(profilesProvider.notifier)
                      .duplicateProfile(item.id),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
