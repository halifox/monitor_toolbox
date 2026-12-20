import 'dart:async';

import 'package:flutter/gestures.dart' show kPrimaryButton;

import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/l10n/app_localizations.dart';
import 'package:monitor_toolbox/src/providers.dart';
import 'package:monitor_toolbox/src/api/vcp_read_result.dart';
import 'package:monitor_toolbox/src/api/vcp_feature.dart';
import 'package:monitor_toolbox/src/api/capabilities_info.dart';

import 'workspace.dart';

import 'package:flutter/services.dart';

({
  bool pending,
  Future<void> Function(int value, {int? maximum, String? action}) submit,
})
_useVcpWrite(BuildContext context, WidgetRef ref, int handle, int code) {
  final key = busyProvider((handle, code));
  final pending = ref.watch(key);
  final t = context.tr;
  return (
    pending: pending,
    submit: (value, {maximum, action}) async {
      if (ref.read(key)) return;
      if (action != null &&
          !await confirmRequest(context, handle, code, value, action)) {
        return;
      }
      if (!context.mounted || ref.read(key)) return;
      final lock = ref.read(key.notifier);
      final status = ref.read(statusProvider(handle).notifier);
      final row = ref.read(feedbackProvider((handle, code)).notifier);
      final old = featureValueProvider((handle: handle, code: code));
      final previous = ref.read(old.exists)
          ? ref.read(old).value?.currentValue
          : null;
      final last = previous == null
          ? ''
          : ' · ${t("上次读取", "Last read")} $previous';
      final id = '0x${hex(code)} → $value';
      lock.state = true;
      status.state = '$id · ${t("正在写入", "Writing…")}';
      row.state = '${status.state}$last';
      final ok = t('回读已确认', 'Confirmed');
      final sent = t('命令已发送，未确认', 'Sent, unverified');
      final lost = t('已写入，回读失败', 'Written, readback failed');
      final different = t('设备返回', 'Device returned');
      final failed = t('写入失败', 'Write failed');
      try {
        final result = await ref.read(writeVcpProvider)(
          handle,
          code,
          value,
          maximum: maximum,
        );
        if (!status.mounted) return;
        final message = switch (result.outcome) {
          WriteOutcome.confirmed => ok,
          WriteOutcome.sent => sent,
          WriteOutcome.mismatch => '$different ${result.actual}',
          WriteOutcome.readFailed => '$lost · ${result.error}',
        };
        status.state = '$id · $message';
        if (row.mounted) {
          row.state = switch (result.outcome) {
            WriteOutcome.confirmed => '',
            WriteOutcome.readFailed => '$id · $lost$last',
            _ => status.state,
          };
        }
      } catch (e) {
        if (status.mounted) status.state = '$id · $failed · $e';
        if (row.mounted) row.state = '$id · $failed$last';
      } finally {
        if (lock.mounted) lock.state = false;
      }
    },
  );
}

Widget? readProblem(
  BuildContext context,
  WidgetRef ref,
  int handle,
  int code,
  String title,
  AsyncValue<VcpReadResult>? data,
) {
  if (data == null) return null;
  if (data.hasError) {
    return _ControlRow(
      title: title,
      control: Wrap(
        children: [
          Text(context.tr('读取失败', 'Read failed')),
          Tooltip(
            message: data.error.toString(),
            child: M3EButton.tonal(
              onPressed: () {
                ref.invalidate(feedbackProvider((handle, code)));
                ref.invalidate(
                  featureValueProvider((handle: handle, code: code)),
                );
              },
              child: Text(context.tr('重试', 'Retry')),
            ),
          ),
        ],
      ),
    );
  }
  if (data.isLoading || !data.hasValue) {
    return _ControlRow(title: title, control: const LinearProgressIndicator());
  }
  return null;
}

class SupportedVcpCodesTile extends StatelessWidget {
  const SupportedVcpCodesTile(this.capabilities, {super.key});
  final AsyncValue<CapabilitiesInfo> capabilities;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return StaticTextListTile(
      l10n.controlCodesSupported,
      capabilities.whenData((value) {
        final codes = value.vcpCodes.toList()..sort();
        return codes.isEmpty
            ? null
            : codes.map((code) => '0x${hex(code)}').join(', ');
      }),
      (value) => value,
    );
  }
}

class SignalSummary extends ConsumerWidget {
  const SignalSummary(
    this.logical,
    this.physical, {
    super.key,
    this.details = false,
  });
  final int logical, physical;
  final bool details;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(displayModeProvider(logical)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        if (mode != null) ...[
          Text(context.tr('Windows 当前显示模式', 'Windows current mode')),
          Text(
            '${mode.width} × ${mode.height} · ${mode.hz > 1 ? mode.hz : "—"} Hz',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ],
        if (details || mode == null) ...[
          Text(context.tr('DDC/CI 时序报告（原始值）', 'DDC/CI timing report (raw)')),
          CurrentTimingTile(physical),
          if (ref.watch(monitorTimingProvider(physical)).value
              case final report?
              when mode != null &&
                  mode.hz > 1 &&
                  (report.verticalHz - mode.hz).abs() > 1)
            Text(
              context.tr(
                '设备报告与 Windows 刷新率不一致，请以当前显示模式为准。',
                'The reported frequency differs from the Windows refresh rate.',
              ),
            ),
        ],
      ],
    );
  }
}

class CurrentTimingTile extends ConsumerWidget {
  const CurrentTimingTile(this.handle, {super.key});
  final int handle;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return StaticTextListTile(
      l10n.currentTiming,
      ref.watch(monitorTimingProvider(handle)),
      (value) => l10n.monitorTimingSummary(
        value.horizontalHz,
        value.verticalHz,
        '0x${hex(value.status)}',
      ),
    );
  }
}

class _ControlRow extends StatelessWidget {
  const _ControlRow({required this.title, required this.control});
  final String title;
  final Widget control;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 480;
        final label = Text(
          title,
          style: Theme.of(context).textTheme.titleSmall,
        );
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [label, control],
                )
              : Row(
                  children: [
                    Expanded(flex: 2, child: label),
                    Expanded(
                      flex: 3,
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: control,
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class StaticTextListTile<T extends Object> extends StatelessWidget {
  const StaticTextListTile(
    this.title,
    this.asyncData,
    this.transform, {
    super.key,
  });
  final String title;
  final AsyncValue<T?> asyncData;
  final String Function(T value) transform;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _ControlRow(
      title: title,
      control: asyncData.when(
        data: (data) => data == null
            ? Text(l10n.noDataAvailable)
            : ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 400),
                child: Text(transform(data)),
              ),
        error: (error, _) => Text(l10n.unavailable),
        loading: () =>
            const SizedBox(width: 140, child: LinearProgressIndicator()),
      ),
    );
  }
}

class SiderListTile extends HookConsumerWidget {
  const SiderListTile(this.handle, this.code, this.title, {super.key});
  final int handle;
  final int code;
  final String title;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = useState<double?>(null);
    final write = _useVcpWrite(context, ref, handle, code);
    final provider = featureValueProvider((handle: handle, code: code));
    final vcpReadResult = ref.watch(provider);
    final maximum = vcpReadResult.value?.maximumValue ?? 100;
    final value =
        draft.value ?? vcpReadResult.value?.currentValue.toDouble() ?? 0;
    final enabled = vcpReadResult.hasValue && maximum > 0 && !write.pending;
    final problem = readProblem(
      context,
      ref,
      handle,
      code,
      title,
      vcpReadResult,
    );
    final editor = useTextEditingController();
    final reading = vcpReadResult.value?.currentValue;
    final timer = useRef<Timer?>(null);
    final focused = useState(false);
    final pointer = useRef<int?>(null);
    final sliderFocus = useFocusNode(
      descendantsAreFocusable: false,
      canRequestFocus: enabled,
    );

    useEffect(() {
      editor.text = write.pending && draft.value != null
          ? draft.value!.round().toString()
          : reading?.toString() ?? '';
      return () => timer.value?.cancel();
    }, [reading, write.pending, enabled]);
    if (problem != null) return problem;
    void preview(double v) {
      draft.value = v;
      editor.text = v.round().toString();
    }

    Future<void> commit(double v) async {
      timer.value?.cancel();
      await write.submit(v.round(), maximum: maximum);
      if (context.mounted) {
        draft.value = null;
        editor.text = ref.read(provider).value?.currentValue.toString() ?? '';
      }
    }

    if (!enabled && maximum <= 0) {
      return _ControlRow(title: title, control: Text('$reading / $maximum'));
    }
    return _ControlRow(
      title: title,
      control: Row(
        spacing: 6,
        children: [
          Expanded(
            child: Focus(
              key: ValueKey('slider-$handle-$code'),
              focusNode: sliderFocus,
              onFocusChange: (value) => focused.value = value,
              canRequestFocus: enabled,
              descendantsAreFocusable: false,
              onKeyEvent: (_, e) {
                if (e is KeyUpEvent || !enabled) return KeyEventResult.ignored;
                final key = e.logicalKey;
                if (key == LogicalKeyboardKey.escape) {
                  timer.value?.cancel();
                  draft.value = null;
                  editor.text = '$reading';
                  return KeyEventResult.handled;
                }
                if (![
                  LogicalKeyboardKey.arrowRight,
                  LogicalKeyboardKey.arrowLeft,
                  LogicalKeyboardKey.arrowUp,
                  LogicalKeyboardKey.arrowDown,
                ].contains(key)) {
                  return KeyEventResult.ignored;
                }
                final delta =
                    key == LogicalKeyboardKey.arrowRight ||
                        key == LogicalKeyboardKey.arrowUp
                    ? 1
                    : -1;
                final next = ((draft.value ?? value) + delta)
                    .clamp(0, maximum)
                    .toDouble();
                preview(next);
                timer.value?.cancel();
                timer.value = Timer(
                  const Duration(milliseconds: 300),
                  () => commit(next),
                );
                return KeyEventResult.handled;
              },
              child: M3EFocusRing(
                focused: focused.value,
                radius: BorderRadius.circular(16),
                child: Listener(
                  onPointerDown: (event) {
                    if (!enabled ||
                        pointer.value != null ||
                        event.buttons != kPrimaryButton) {
                      return;
                    }
                    pointer.value = event.pointer;
                    timer.value?.cancel();
                    sliderFocus.requestFocus();
                  },
                  onPointerCancel: (event) {
                    if (pointer.value != event.pointer) return;
                    pointer.value = null;
                    draft.value = null;
                    editor.text = '$reading';
                  },
                  // M3E also ends a tap when a drag takes over. Submit only
                  // after the release event and its gesture callbacks complete.
                  onPointerUp: (event) {
                    if (pointer.value != event.pointer) return;
                    scheduleMicrotask(() {
                      if (!context.mounted || pointer.value != event.pointer) {
                        return;
                      }
                      pointer.value = null;
                      final latest = draft.value;
                      if (latest != null) commit(latest);
                    });
                  },
                  child: M3ESlider(
                    size: M3ESliderSize.s,
                    enabled: enabled,
                    semanticLabel: title,
                    label: value.toStringAsFixed(0),
                    min: 0,
                    max: maximum.toDouble(),
                    value: value.clamp(0, maximum.toDouble()),
                    onChanged: enabled ? preview : null,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 72,
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): () {
                  editor.text = '$reading';
                  draft.value = null;
                  timer.value?.cancel();
                },
              },
              child: TextField(
                controller: editor,
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                enabled: enabled,
                onSubmitted: (s) {
                  final n = int.tryParse(s);
                  if (n == null || n < 0 || n > maximum) {
                    editor.text = '$reading';
                    ref.read(statusProvider(handle).notifier).state =
                        '0 – $maximum';
                    return;
                  }
                  commit(n.toDouble());
                },
              ),
            ),
          ),
          Text(' / $maximum'),
        ],
      ),
    );
  }
}

class ComboBoxListTile extends HookConsumerWidget {
  const ComboBoxListTile(
    this.handle,
    this.code,
    this.title,
    this.options, {
    super.key,
    this.enabledValues,
  });
  final int handle;
  final int code;
  final String title;
  final Map<int, String> options;
  final Set<int>? enabledValues;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final write = _useVcpWrite(context, ref, handle, code);
    final capabilities = ref.watch(monitorCapabilitiesProvider(handle)).value;
    final access = vcpAccess(code, version: capabilities?.mccsVersion);
    final writeOnly = access == VcpAccess.writeOnly;
    final readResult = writeOnly
        ? null
        : ref.watch(featureValueProvider((handle: handle, code: code)));
    final problem = readProblem(context, ref, handle, code, title, readResult);
    final canWrite =
        !write.pending &&
        switch (access) {
          VcpAccess.writeOnly => capabilities?.vcpCodes.contains(code) ?? false,
          VcpAccess.readWrite => readResult?.hasValue ?? false,
          _ => false,
        };
    final allowed = enabledValues ?? capabilities?.vcpValues[code];
    final current = readResult?.value?.currentValue;
    final staged = useState<int?>(null);
    final risky = const {0x60, 0xD0, 0xD6}.contains(code);
    if (problem != null) return problem;
    final optionEntries = <int, String>{
      ...options,
      if (allowed != null)
        for (final value in allowed)
          if (!options.containsKey(value))
            value: '0x${value.toRadixString(16).toUpperCase()}',
      if (current != null && !options.containsKey(current))
        current: '0x${current.toRadixString(16).toUpperCase()}',
    }.entries;
    return _ControlRow(
      title: title,
      control: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          if (risky)
            Text(
              '${context.tr("上次读取", "Last read")} · ${options[current] ?? current ?? "—"}',
            ),
          DropdownButton<int>(
            isExpanded: true,
            borderRadius: BorderRadius.circular(16),
            hint: Text(l10n.unavailable),
            value: staged.value ?? current,
            onChanged: canWrite
                ? (value) async {
                    if (risky) {
                      staged.value = value;
                    } else if (value != null) {
                      await write.submit(value);
                    }
                  }
                : null,
            items: optionEntries.map((entry) {
              final bool isEnabled =
                  allowed == null ||
                  allowed.isEmpty ||
                  allowed.contains(entry.key);
              return DropdownMenuItem<int>(
                value: entry.key,
                enabled: canWrite && isEnabled,
                child: Text(
                  entry.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
          ),
          if (risky)
            M3EButton.tonal(
              onPressed: canWrite && staged.value != null
                  ? () async {
                      final target = staged.value!;
                      await write.submit(
                        target,
                        action:
                            '$title · ${options[current] ?? current ?? "—"} → ${options[target] ?? target}',
                      );
                      if (context.mounted) staged.value = null;
                    }
                  : null,
              child: Text(context.tr('应用…', 'Apply…')),
            ),
        ],
      ),
    );
  }
}

class NumericListTile extends HookConsumerWidget {
  const NumericListTile(
    this.handle,
    this.code,
    this.title, {
    super.key,
    this.transform = defaultTransform,
  });
  final int handle;
  final int code;
  final String title;
  final String Function(VcpReadResult) transform;
  static String defaultTransform(VcpReadResult value) =>
      value.currentValue.toString();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final controller = useTextEditingController();
    final write = _useVcpWrite(context, ref, handle, code);
    final capabilities = ref.watch(monitorCapabilitiesProvider(handle)).value;
    final access = vcpAccess(code, version: capabilities?.mccsVersion);
    final readResult = access == VcpAccess.writeOnly
        ? null
        : ref.watch(featureValueProvider((handle: handle, code: code)));
    final problem = readProblem(context, ref, handle, code, title, readResult);
    final canWrite =
        !write.pending &&
        switch (access) {
          VcpAccess.writeOnly => capabilities?.vcpCodes.contains(code) ?? false,
          VcpAccess.readWrite => readResult?.hasValue ?? false,
          _ => false,
        };
    final current = readResult?.value;
    useEffect(() {
      if (current != null) controller.text = transform(current);
      return null;
    }, [current]);
    if (problem != null) return problem;
    return _ControlRow(
      title: title,
      control: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: <Widget>[
          SizedBox(width: 130, child: TextField(controller: controller)),
          M3EButton.filled(
            onPressed: canWrite
                ? () async {
                    final value = int.tryParse(controller.text.trim());
                    if (value == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.vcpWriteFailed)),
                      );
                      return;
                    }
                    await write.submit(value);
                    if (context.mounted && current != null) {
                      final confirmed = ref
                          .read(
                            featureValueProvider((handle: handle, code: code)),
                          )
                          .value;
                      if (confirmed != null) {
                        controller.text = transform(confirmed);
                      }
                    }
                  }
                : null,
            child: Text(l10n.write),
          ),
        ],
      ),
    );
  }
}

class ActionListTile extends HookConsumerWidget {
  const ActionListTile(
    this.handle,
    this.code,
    this.title,
    this.options, {
    super.key,
  });
  final int handle;
  final int code;
  final String title;
  final Map<int, String> options;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final write = _useVcpWrite(context, ref, handle, code);
    final capabilities = ref.watch(monitorCapabilitiesProvider(handle));
    final access = vcpAccess(code, version: capabilities.value?.mccsVersion);
    final canWrite = switch (access) {
      VcpAccess.writeOnly =>
        capabilities.value?.vcpCodes.contains(code) ?? false,
      VcpAccess.readWrite =>
        ref.watch(featureValueProvider((handle: handle, code: code))).hasValue,
      _ => false,
    };
    final allowed = capabilities.value?.vcpValues[code];
    if (access == VcpAccess.readWrite) {
      final read = ref.watch(
        featureValueProvider((handle: handle, code: code)),
      );
      final problem = readProblem(context, ref, handle, code, title, read);
      if (problem != null) return problem;
    }
    return _ControlRow(
      title: title,
      control: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: <Widget>[
          if (code == 0x8D)
            Text(
              options[ref
                      .watch(featureValueProvider((handle: handle, code: code)))
                      .value
                      ?.currentValue] ??
                  '—',
            ),
          ...options.entries.map((item) {
            return M3EButton.tonal(
              onPressed:
                  canWrite &&
                      !write.pending &&
                      (allowed == null ||
                          allowed.isEmpty ||
                          allowed.contains(item.key))
                  ? () => write.submit(
                      item.key,
                      action: const {1, 4, 5, 6, 8, 10, 0xB0}.contains(code)
                          ? '$title · ${item.value}'
                          : null,
                    )
                  : null,
              child: Text(item.value),
            );
          }),
        ],
      ),
    );
  }
}

class TextListTile extends HookConsumerWidget {
  const TextListTile(
    this.handle,
    this.code,
    this.title,
    this.transform, {
    super.key,
  });
  final int handle;
  final int code;
  final String title;
  final String Function(VcpReadResult value) transform;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final readResult = ref.watch(
      featureValueProvider((handle: handle, code: code)),
    );
    final problem = readProblem(context, ref, handle, code, title, readResult);
    if (problem != null) return problem;
    return _ControlRow(
      title: title,
      control: readResult.when(
        data: (data) => Text(transform(data)),
        error: (error, _) => Text(l10n.unavailable),
        loading: () =>
            const SizedBox(width: 140, child: LinearProgressIndicator()),
      ),
    );
  }
}
