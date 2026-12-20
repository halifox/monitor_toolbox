import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/l10n/app_localizations.dart';

import '../providers.dart';
import 'advanced_vcp_panel.dart';
import 'monitor_controls.dart';
import 'monitor_information.dart';
import 'control_tiles.dart';
import 'workspace.dart';

class MonitorPage extends HookConsumerWidget {
  const MonitorPage(
    this.handle,
    this.logicalHandle, {
    super.key,
    required this.toolbar,
    required this.pageFocus,
    required this.bodyFocus,
    required this.initialSection,
    required this.onSectionChanged,
  });
  final int handle, logicalHandle, initialSection;
  final Widget toolbar;
  final FocusNode pageFocus, bodyFocus;
  final ValueChanged<int> onSectionChanged;
  static const pages = [
    [
      [Section.quick, Section.input],
    ],
    [
      [Section.picture, Section.signal, Section.tv],
      [
        Section.preset,
        Section.rgb,
        Section.axes,
        Section.light,
        Section.enhance,
      ],
      [
        Section.region,
        Section.size,
        Section.shape,
        Section.linear,
        Section.window,
      ],
    ],
    [
      [Section.sound, Section.effects],
      [Section.osd, Section.links, Section.power],
      [Section.store, Section.partial, Section.reset],
      [Section.maintenance, Section.other],
    ],
    [
      [Section.status, Section.more],
      <Section>[],
    ],
    [
      <Section>[],
      [Section.dpvl, Section.origin, Section.packets],
    ],
  ];
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final t = context.tr;
    final labels = [
      t('概览', 'Overview'),
      t('画面', 'Picture'),
      t('设备', 'Device'),
      l.monitorInformationTab,
      l.monitorDiagnosticsTab,
    ];
    final subs = [
      <String>[],
      [t('图像', 'Image'), t('色彩', 'Color'), t('几何', 'Geometry')],
      [
        t('音频', 'Audio'),
        t('设备设置', 'Settings'),
        t('存储与恢复', 'Save and restore'),
        t('维护与其他', 'Maintenance'),
      ],
      [t('身份与时序', 'Identity and timing'), t('协议数据', 'Protocol data')],
      [t('高级 VCP', 'Advanced VCP'), 'DPVL'],
    ];
    final search = useFocusNode();
    final page = initialSection ~/ 10;
    final sub = initialSection % 10;
    final last = useMemoized(() => List.filled(5, 0));
    last[page] = sub;
    void go(int index) => onSectionChanged(index * 10 + last[index]);
    final caps = ref.watch(monitorCapabilitiesProvider(handle));
    final groups = pages[page][sub];
    final controls = MonitorControls(handle, groups);
    final show = ref.watch(showMissingProvider(handle));
    final state = ref.watch(statusProvider(handle));
    final content = switch (page) {
      0 => Pair(
        controls,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              t('当前信号', 'Current signal'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            M3ECard(
              variant: M3ECardVariant.filled,
              padding: const EdgeInsets.all(16),
              child: SignalSummary(logicalHandle, handle),
            ),
            Text(
              t('设备身份', 'Identity'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            M3ECard(
              variant: M3ECardVariant.filled,
              padding: const EdgeInsets.all(16),
              child: IdentityRows({
                'EDID':
                    ref
                        .watch(monitorEdidProvider(logicalHandle))
                        .value
                        ?.manufacturerName ??
                    '—',
                'DDC model': caps.value?.model ?? '—',
                'MCCS': caps.value?.mccsVersion ?? '—',
              }),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                M3EButton.tonal(
                  icon: const Icon(Icons.info_outline),
                  onPressed: () => onSectionChanged(30),
                  label: Text(t('查看设备信息', 'View details')),
                ),
                M3EButton.outlined(
                  icon: const Icon(Icons.terminal),
                  onPressed: () => onSectionChanged(40),
                  label: Text(t('高级 VCP', 'Advanced VCP')),
                ),
              ],
            ),
          ],
        ),
      ),
      3 => MonitorInformation(
        handle,
        logicalHandle,
        searchFocus: search,
        protocol: sub == 1,
        details: controls,
        onInspect: (code) {
          ref.read(draftProvider(handle).notifier).state = (
            '0x${hex(code)}',
            '',
          );
          onSectionChanged(40);
        },
      ),
      4 when sub == 0 => AdvancedVcpPanel(handle, initiallyExpanded: true),
      _ => controls,
    };
    return CallbackShortcuts(
      bindings: {
        if (page == 3 && sub == 1)
          const SingleActivator(LogicalKeyboardKey.keyF, control: true):
              search.requestFocus,
        for (var i = 0; i < 5; i++)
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
              go(i),
      },
      child: LayoutBuilder(
        builder: (context, size) {
          final compact = size.maxWidth < 600;
          final extended = size.maxWidth >= 1200;
          final scheme = Theme.of(context).colorScheme;
          const icons = [
            Icons.dashboard_outlined,
            Icons.tune,
            Icons.settings_outlined,
            Icons.info_outline,
            Icons.monitor_heart_outlined,
          ];
          const selectedIcons = [
            Icons.dashboard,
            Icons.tune,
            Icons.settings,
            Icons.info,
            Icons.monitor_heart,
          ];
          final navigation = Focus(
            focusNode: pageFocus,
            child: compact
                ? M3ENavigationBar(
                    selectedIndex: page,
                    onDestinationSelected: go,
                    destinations: [
                      for (int i = 0; i < labels.length; i++)
                        M3ENavigationBarDestination(
                          icon: Icon(icons[i]),
                          selectedIcon: Icon(selectedIcons[i]),
                          label: labels[i],
                          semanticLabel: labels[i],
                        ),
                    ],
                  )
                : M3ENavigationRail(
                    type: extended
                        ? M3ENavigationRailType.alwaysExpand
                        : M3ENavigationRailType.alwaysCollapse,
                    expandedWidth: 224,
                    selectedIndex: page,
                    onDestinationSelected: go,
                    sections: [
                      M3ENavigationRailSection(
                        header: extended
                            ? Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  24,
                                  8,
                                  20,
                                ),
                                child: Text(
                                  'Monitor Toolbox',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              )
                            : null,
                        destinations: [
                          for (int i = 0; i < labels.length; i++)
                            M3ENavigationRailDestination(
                              icon: Icon(icons[i]),
                              selectedIcon: Icon(selectedIcons[i]),
                              label: labels[i],
                              semanticLabel: labels[i],
                            ),
                        ],
                      ),
                    ],
                  ),
          );
          final panel = Material(
            color: scheme.surfaceContainerLowest,
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(compact ? 20 : 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (page != 0)
                  M3ETabs(
                    key: ValueKey(page),
                    variant: M3ETabsVariant.secondary,
                    scrollable: size.maxWidth < 720,
                    selectedIndex: sub,
                    onTabSelected: (i) => onSectionChanged(page * 10 + i),
                    tabs: [
                      for (final label in subs[page]) M3ETab(label: label),
                    ],
                  ),
                Expanded(
                  child: Focus(
                    focusNode: bodyFocus,
                    child: SingleChildScrollView(
                      key: PageStorageKey((handle, initialSection)),
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [
                          if (caps.hasError ||
                              caps.value?.vcpCodes.isEmpty == true)
                            ListTile(
                              leading: const Icon(Icons.warning_amber_rounded),
                              title: Text(
                                caps.hasError
                                    ? t(
                                        '能力读取失败，仅尝试基础控制',
                                        'Capabilities failed. Limited controls only.',
                                      )
                                    : t(
                                        '未提供 VCP 列表，仅尝试基础控制',
                                        'No VCP list. Limited controls only.',
                                      ),
                              ),
                              subtitle: Text(
                                '10 / 12 / 60 / 62 / D6 / DF\n${caps.error ?? ""}',
                              ),
                              trailing: M3EButton.tonal(
                                onPressed: () => ref.invalidate(
                                  monitorCapabilitiesProvider(handle),
                                ),
                                child: Text(t('重试', 'Retry')),
                              ),
                            ),
                          if (groups.isNotEmpty && page != 0)
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilterChip(
                                selected: show,
                                onSelected: (v) =>
                                    ref
                                            .read(
                                              showMissingProvider(handle)
                                                  .notifier,
                                            )
                                            .state =
                                        v,
                                label: Text(t('显示未提供项', 'Show unavailable')),
                              ),
                            ),
                          if (caps.isLoading && page != 4)
                            const LinearProgressIndicator(),
                          content,
                          if (page == 2 && sub == 2) _WindowsSave(handle),
                        ],
                      ),
                    ),
                  ),
                ),
                if (state.isNotEmpty)
                  Semantics(
                    liveRegion: true,
                    child: ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(
                        state,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        tooltip: MaterialLocalizations.of(context)
                            .closeButtonTooltip,
                        icon: const Icon(Icons.close),
                        onPressed: () => ref.invalidate(statusProvider(handle)),
                      ),
                    ),
                  ),
              ],
            ),
          );
          final workspace = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              toolbar,
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(compact ? 8 : 16),
                  child: panel,
                ),
              ),
            ],
          );
          return Column(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!compact) navigation,
                    Expanded(
                      key: const ValueKey('device-workspace'),
                      child: workspace,
                    ),
                  ],
                ),
              ),
              if (compact) navigation,
            ],
          );
        },
      ),
    );
  }
}

class _WindowsSave extends ConsumerWidget {
  const _WindowsSave(this.handle);
  final int handle;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tr;
    final key = busyProvider((handle, -1));
    final pending = ref.watch(key);
    return ExpansionTile(
      title: Text(t('其他保存方式', 'Other save methods')),
      children: [
        Wrap(
          spacing: 12,
          children: [
            const Text('Windows · SaveCurrentSettings'),
            M3EButton.tonal(
              onPressed: pending
                  ? null
                  : () async {
                      final lock = ref.read(key.notifier);
                      final status = ref.read(statusProvider(handle).notifier);
                      final ok = t(
                        'Windows 保存命令已发送',
                        'Windows save command sent',
                      );
                      final failed = t('保存失败', 'Save failed');
                      lock.state = true;
                      try {
                        ref.invalidate(saveMonitorSettingsProvider(handle));
                        await ref.read(
                          saveMonitorSettingsProvider(handle).future,
                        );
                        if (status.mounted) status.state = ok;
                      } catch (e) {
                        if (status.mounted) status.state = '$failed · $e';
                      } finally {
                        if (lock.mounted) lock.state = false;
                      }
                    },
              child: Text(pending ? '…' : t('保存到显示器', 'Save to display')),
            ),
          ],
        ),
      ],
    );
  }
}
