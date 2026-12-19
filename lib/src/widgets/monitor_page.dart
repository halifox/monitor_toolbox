import 'package:fluent_ui/fluent_ui.dart';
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
    required this.pageFocus,
    required this.bodyFocus,
    required this.initialSection,
    required this.onSectionChanged,
  });
  final int handle, logicalHandle, initialSection;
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
              style: FluentTheme.of(context).typography.subtitle,
            ),
            Card(child: SignalSummary(logicalHandle, handle)),
            Text(
              t('设备身份', 'Identity'),
              style: FluentTheme.of(context).typography.subtitle,
            ),
            Card(
              child: Text(
                'EDID   ${ref.watch(monitorEdidProvider(logicalHandle)).value?.manufacturerName ?? "—"}\nDDC model   ${caps.value?.model ?? "—"}\nMCCS   ${caps.value?.mccsVersion ?? "—"}',
                style: const TextStyle(height: 1.8),
              ),
            ),
            Button(
              onPressed: () => onSectionChanged(30),
              child: Text(t('查看设备信息 →', 'View details →')),
            ),
            Button(
              onPressed: () => onSectionChanged(40),
              child: Text(t('高级 VCP →', 'Advanced VCP →')),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Focus(focusNode: pageFocus, child: _Navigation(labels, page, go)),
          if (page != 0)
            _Navigation(
              subs[page],
              sub,
              (i) => onSectionChanged(page * 10 + i),
              secondary: true,
            ),
          const Divider(),
          Expanded(
            child: Focus(
              focusNode: bodyFocus,
              child: SingleChildScrollView(
                key: PageStorageKey((handle, initialSection)),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    if (caps.hasError || caps.value?.vcpCodes.isEmpty == true)
                      InfoBar(
                        severity: InfoBarSeverity.warning,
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
                        content: Text(
                          '10 / 12 / 60 / 62 / D6 / DF\n${caps.error ?? ""}',
                        ),
                        action: Button(
                          onPressed: () => ref.invalidate(
                            monitorCapabilitiesProvider(handle),
                          ),
                          child: Text(t('重试', 'Retry')),
                        ),
                      ),
                    if (groups.isNotEmpty && page != 0)
                      Checkbox(
                        checked: show,
                        onChanged: (v) =>
                            ref
                                    .read(showMissingProvider(handle).notifier)
                                    .state =
                                v ?? false,
                        content: Text(t('显示未提供项', 'Show unavailable')),
                      ),
                    if (caps.isLoading && page != 4) const ProgressBar(),
                    content,
                    if (page == 2 && sub == 2) _WindowsSave(handle),
                  ],
                ),
              ),
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Semantics(
              liveRegion: true,
              child: Text(
                state.isEmpty ? 'DDC/CI   ·   ${labels[page]}' : state,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Navigation extends HookWidget {
  const _Navigation(
    this.labels,
    this.index,
    this.select, {
    this.secondary = false,
  });
  final List<String> labels;
  final int index;
  final ValueChanged<int> select;
  final bool secondary;
  @override
  Widget build(BuildContext context) {
    final nodes = useMemoized(
      () => List.generate(labels.length, (_) => FocusNode()),
      [labels.length],
    );
    useEffect(
      () => () {
        for (final node in nodes) {
          node.dispose();
        }
      },
      [nodes],
    );
    void move(int delta) {
      final current = nodes.indexWhere((n) => n.hasFocus);
      final next = (current + delta) % labels.length;
      select(next);
      nodes[next].requestFocus();
    }

    return LayoutBuilder(
      builder: (context, box) {
        if (secondary && box.maxWidth < 540) {
          return Align(
            alignment: Alignment.centerLeft,
            child: ComboBox<int>(
              value: index,
              items: [
                for (int i = 0; i < labels.length; i++)
                  ComboBoxItem(value: i, child: Text(labels[i])),
              ],
              onChanged: (i) {
                if (i != null) select(i);
              },
            ),
          );
        }
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () => move(-1),
            const SingleActivator(LogicalKeyboardKey.arrowRight): () => move(1),
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Wrap(
              spacing: 4,
              runSpacing: 2,
              children: [
                for (int i = 0; i < labels.length; i++)
                  if (secondary)
                    ToggleButton(
                      focusNode: nodes[i],
                      checked: index == i,
                      onChanged: (_) => select(i),
                      child: Text(labels[i]),
                    )
                  else
                    Semantics(
                      selected: index == i,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              width: 3,
                              color: index == i
                                  ? FluentTheme.of(context).accentColor.light
                                  : Colors.transparent,
                            ),
                          ),
                        ),
                        child: Button(
                          focusNode: nodes[i],
                          style: ButtonStyle(
                            shape: const WidgetStatePropertyAll(
                              RoundedRectangleBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(4),
                                ),
                              ),
                            ),
                            backgroundColor: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.hovered)
                                  ? Colors.white.withValues(alpha: 0.07)
                                  : Colors.transparent,
                            ),
                            padding: WidgetStatePropertyAll(
                              EdgeInsets.symmetric(
                                horizontal: box.maxWidth < 500 ? 7 : 14,
                                vertical: 8,
                              ),
                            ),
                          ),
                          onPressed: () => select(i),
                          child: Text(
                            labels[i],
                            style: TextStyle(
                              fontWeight: index == i
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        );
      },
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
    return Expander(
      header: Text(t('其他保存方式', 'Other save methods')),
      content: Wrap(
        spacing: 12,
        children: [
          const Text('Windows · SaveCurrentSettings'),
          Button(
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
    );
  }
}
