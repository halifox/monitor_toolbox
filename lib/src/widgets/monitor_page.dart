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
import '../providers/settings_provider.dart';
import '../api/vcp_feature.dart';
import 'workspace.dart';

final monitorPageStorageProvider = Provider.family<PageStorageBucket, int>(
  (_, _) => PageStorageBucket(),
);

class MonitorPage extends HookConsumerWidget {
  const MonitorPage(
    this.handle,
    this.logicalHandle, {
    required this.toolbar,
    this.onRefresh,
    super.key,
  });
  final int handle, logicalHandle;
  final Widget toolbar;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tr;
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final heading = theme.textTheme.titleMedium;
    final caps = ref.watch(monitorCapabilitiesProvider(handle));
    final mode = ref.watch(controlModeProvider);
    final status = ref.watch(statusProvider(handle));
    final bucket = ref.watch(monitorPageStorageProvider(handle));
    final scroll = useScrollController(
      initialScrollOffset:
          bucket.readState(context, identifier: 'scroll') as double? ?? 0,
      keepScrollOffset: false,
      keys: [bucket],
    );
    final focus = useFocusNode();
    final advanced = useMemoized(ExpansibleController.new);
    final anchor = useMemoized(GlobalKey.new);
    final revision = useState(0);
    useEffect(() => advanced.dispose, [advanced]);
    bool storedExpansion(String section) =>
        bucket.readState(context, identifier: section) as bool? ?? false;
    void storeExpansion(String section, bool expanded) =>
        bucket.writeState(context, expanded, identifier: section);
    void inspect([int? code]) {
      if (code != null) {
        ref.read(draftProvider(handle).notifier).state = ('0x${hex(code)}', '');
        revision.value++;
      }
      advanced.expand();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && anchor.currentContext != null) {
          Scrollable.ensureVisible(anchor.currentContext!, alignment: 0.1);
        }
      });
    }

    Widget info(bool protocol) => ExpansionTile(
      key: ValueKey((handle, protocol)),
      initiallyExpanded: storedExpansion(protocol ? 'protocol' : 'info'),
      onExpansionChanged: (expanded) =>
          storeExpansion(protocol ? 'protocol' : 'info', expanded),
      title: Text(
        protocol ? t('协议数据', 'Protocol data') : l.monitorInformationTab,
        style: heading,
      ),
      minTileHeight: 48,
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      leading: Icon(
        protocol ? Icons.data_object : Icons.info_outline,
        size: 18,
      ),
      children: [
        MonitorInformation(
          handle,
          logicalHandle,
          searchFocus: focus,
          protocol: protocol,
          details: const SizedBox.shrink(),
          onInspect: inspect,
        ),
      ],
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.digit5, control: true):
            inspect,
      },
      child: Focus(
        autofocus: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            toolbar,
            Expanded(
              child: NotificationListener<ScrollUpdateNotification>(
                onNotification: (notification) {
                  if (notification.depth == 0) {
                    bucket.writeState(
                      context,
                      notification.metrics.pixels,
                      identifier: 'scroll',
                    );
                  }
                  return false;
                },
                child: SingleChildScrollView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: PageStorage(
                        bucket: bucket,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 12,
                          children: [
                            if (caps.isLoading)
                              const LinearProgressIndicator()
                            else ...[
                              if (caps.hasError ||
                                  caps.value?.vcpCodes.isEmpty == true)
                                ListTile(
                                  leading: const Icon(
                                    Icons.warning_amber_rounded,
                                  ),
                                  title: Text(
                                    !caps.hasError
                                        ? t(
                                            '显示器未声明 VCP 功能',
                                            'No VCP features advertised.',
                                          )
                                        : mode == VcpControlMode.standard
                                        ? t(
                                            '能力数据不可用，仅尝试基础控制',
                                            'Capabilities unavailable. Limited controls only.',
                                          )
                                        : t(
                                            '能力数据不可用，可手动探测',
                                            'Capabilities unavailable. Probe individual features.',
                                          ),
                                  ),
                                  trailing: TextButton(
                                    onPressed: () => ref.invalidate(
                                      monitorCapabilitiesProvider(handle),
                                    ),
                                    child: Text(t('重试', 'Retry')),
                                  ),
                                ),
                              if (mode != VcpControlMode.standard)
                                _ProbeToolbar(handle, onRefresh),
                              MonitorControls(handle),
                            ],
                            Material(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerLow,
                              borderRadius: BorderRadius.circular(16),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  info(false),
                                  info(true),
                                  ExpansionTile(
                                    key: anchor,
                                    controller: advanced,
                                    initiallyExpanded: storedExpansion(
                                      'diagnostics',
                                    ),
                                    onExpansionChanged: (value) =>
                                        storeExpansion('diagnostics', value),
                                    leading: const Icon(
                                      Icons.terminal,
                                      size: 18,
                                    ),
                                    minTileHeight: 48,
                                    title: Text(
                                      l.monitorDiagnosticsTab,
                                      style: heading,
                                    ),
                                    children: [
                                      AdvancedVcpPanel(
                                        handle,
                                        key: ValueKey(revision.value),
                                        initiallyExpanded: true,
                                      ),
                                    ],
                                  ),
                                  _WindowsSave(
                                    handle,
                                    initiallyExpanded: storedExpansion('save'),
                                    onExpansionChanged: (expanded) =>
                                        storeExpansion('save', expanded),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (status.isNotEmpty)
              Semantics(
                liveRegion: true,
                child: ListTile(
                  leading: const Icon(Icons.info_outline, size: 18),
                  title: Text(
                    status,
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
      ),
    );
  }
}

class _ProbeToolbar extends HookConsumerWidget {
  const _ProbeToolbar(this.handle, this.onRefresh);
  final int handle;
  final VoidCallback? onRefresh;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cap = ref.watch(monitorCapabilitiesProvider(handle)).value;
    final t = context.tr;
    final force = ref.watch(controlModeProvider) == VcpControlMode.force;
    final codes =
        Section.values.expand((group) => group.codes).toSet().where((code) {
          final access = vcpAccess(code, version: cap?.mccsVersion);
          return access == VcpAccess.readOnly || access == VcpAccess.readWrite;
        }).toList()..sort(
          (a, b) => (canProbeVcp(a, cap) ? 0 : 1).compareTo(
            canProbeVcp(b, cap) ? 0 : 1,
          ),
        );
    final running = useState(false);
    final cancelled = useState(false);
    final run = useRef(0);
    var completed = 0;
    var successful = 0;
    for (final code in codes) {
      final key = featureValueProvider((handle: handle, code: code));
      if (!ref.watch(key.exists)) continue;
      final result = ref.watch(key);
      if (result.isLoading) continue;
      completed++;
      if (result.hasValue && !result.hasError) successful++;
    }
    Future<void> probe() async {
      final id = ++run.value;
      if (running.value) {
        running.value = false;
        cancelled.value = true;
        return;
      }
      final active = ref.read(displaySessionProvider).capture();
      running.value = true;
      cancelled.value = false;
      bool current() => context.mounted && id == run.value;
      try {
        for (final code in codes) {
          if (!current() || !active()) break;
          final key = featureValueProvider((handle: handle, code: code));
          if (ref.read(key.exists) && ref.read(key).hasError) {
            ref.invalidate(key);
          }
          try {
            await ref.read(key.future);
          } catch (_) {
            // The feature's cached error remains available for its retry.
          }
        }
      } finally {
        if (current()) running.value = false;
      }
    }

    final progress = '$completed / ${codes.length} ${t("已探测", "checked")}';
    final colors = Theme.of(context).colorScheme;
    final stats = DefaultTextStyle(
      style: Theme.of(context).textTheme.bodySmall!
          .copyWith(color: colors.onSurfaceVariant),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          Text('${cap?.vcpCodes.length ?? 0} ${t("已声明", "advertised")}'),
          Text(progress),
          Text(
            '$successful ${t("成功", "successful")}',
            style: TextStyle(color: colors.primary),
          ),
          Text(
            '${completed - successful} ${t("失败", "failed")}',
            style: TextStyle(
              color: completed > successful ? colors.error : null,
            ),
          ),
          if (cancelled.value) Text(t('已取消', 'Cancelled')),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final compact =
            box.maxWidth <
            640 * MediaQuery.textScalerOf(context).scale(12) / 12;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            M3EToolbar(
              screenOffset: 0,
              titleText: force
                  ? t('C · 强制模式', 'C · Force')
                  : t('B · 探测模式', 'B · Probe'),
              subtitle: compact ? null : stats,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!compact)
                    IconButton(
                      tooltip: t('刷新', 'Refresh'),
                      onPressed: running.value ? null : onRefresh,
                      icon: const Icon(Icons.refresh),
                    ),
                  TextButton(
                    onPressed: codes.isEmpty ? null : probe,
                    child: Text(
                      running.value
                          ? t('取消', 'Cancel')
                          : t('全部探测', 'Probe all'),
                    ),
                  ),
                ],
              ),
            ),
            if (compact)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                child: stats,
              ),
            if (running.value)
              LinearProgressIndicator(value: completed / codes.length),
          ],
        );
      },
    );
  }
}

class _WindowsSave extends ConsumerWidget {
  const _WindowsSave(
    this.handle, {
    required this.initiallyExpanded,
    required this.onExpansionChanged,
  });
  final int handle;
  final bool initiallyExpanded;
  final ValueChanged<bool> onExpansionChanged;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tr;
    final key = busyProvider((handle, -1));
    final pending = ref.watch(key);
    return ExpansionTile(
      minTileHeight: 48,
      leading: const Icon(Icons.save_outlined, size: 18),
      title: Text(
        t('其他保存方式', 'Other save methods'),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      initiallyExpanded: initiallyExpanded,
      onExpansionChanged: onExpansionChanged,
      children: [
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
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
