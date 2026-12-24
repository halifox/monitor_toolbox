import 'package:flutter/services.dart';

import '../api/vcp_feature.dart';
import '../providers/settings_provider.dart';
import 'control_tiles.dart';
import 'monitor_controls.dart';
import 'workspace.dart';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/l10n/app_localizations.dart';
import 'package:monitor_toolbox/src/providers.dart';
import 'package:monitor_toolbox/src/widgets/soft_group.dart';

class AdvancedVcpPanel extends HookConsumerWidget {
  const AdvancedVcpPanel(
    this.handle, {
    super.key,
    this.initiallyExpanded = false,
  });

  final int handle;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final t = context.tr;
    final draft = ref.read(draftProvider(handle));
    final codeInput = useTextEditingController(text: draft.$1);
    final valueInput = useTextEditingController(text: draft.$2);
    final history = ref.watch(historyProvider(handle));
    final cap = monitorCapabilitiesProvider(handle);
    final capabilityState = ref.watch(cap);
    final caps = capabilityState.value;
    useListenable(codeInput);
    useListenable(valueInput);
    final value = int.tryParse(valueInput.text.trim());
    final validValue = value != null && value >= 0 && value <= 65535;
    final lastWrite = useState<int?>(null);
    void saveDraft(String _) => ref.read(draftProvider(handle).notifier).state =
        (codeInput.text, valueInput.text);
    final raw = codeInput.text.trim().replaceFirst(
      RegExp('^0x', caseSensitive: false),
      '',
    );
    final selected = RegExp(r'^[0-9a-fA-F]{1,2}$').hasMatch(raw)
        ? int.parse(raw, radix: 16)
        : null;
    final access = selected == null
        ? null
        : vcpAccess(selected, version: caps?.mccsVersion);
    final mode = ref.watch(controlModeProvider);
    final readingProvider = selected == null
        ? null
        : featureValueProvider((handle: handle, code: selected));
    final reading = readingProvider != null && ref.watch(readingProvider.exists)
        ? ref.watch(readingProvider)
        : null;
    final featureControl = selected == null
        ? null
        : control(handle, selected, l10n);
    final maximum = featureControl is SiderListTile
        ? reading?.value?.maximumValue
        : null;
    final canRead =
        selected != null &&
        access != null &&
        !capabilityState.isLoading &&
        canReadScalarVcp(selected, access, caps, mode);
    final canWrite =
        selected != null &&
        access != null &&
        !capabilityState.isLoading &&
        canWriteScalarVcp(
          selected,
          access,
          caps,
          mode,
          readSucceeded: reading is AsyncData,
          readFailed: reading?.hasError ?? false,
        );
    final knownOptions = switch (featureControl) {
      ComboBoxListTile(:final options) ||
      ActionListTile(:final options) => options.keys,
      _ => null,
    };
    final advertised = caps?.vcpValues[selected];
    final allowedValue =
        validValue &&
        isScalarVcpValueAllowed(value, advertised, mode, maximum: maximum) &&
        (knownOptions == null ||
            knownOptions.contains(value) ||
            (advertised?.contains(value) ?? false));
    final name = featureNames(l10n)[selected] ?? t('未知功能', 'Unknown feature');
    final claimed = caps == null
        ? '—'
        : caps.vcpCodes.contains(selected)
        ? t('已声明', 'Advertised')
        : t('未声明', 'Not advertised');
    final locked = ref.watch(busyProvider((handle, selected ?? -2)));
    final busy = useState(false);
    final result = useState<String?>(null);
    final error = useState<String?>(null);

    Future<void> execute({required bool write}) async {
      if (busy.value) return;

      error.value = null;
      result.value = null;

      final code = selected;
      if (code == null ||
          locked ||
          (write ? (!canWrite || !allowedValue) : !canRead)) {
        return;
      }
      final active = ref.read(displaySessionProvider).capture();
      lastWrite.value = null;
      if (write &&
          !await confirmRequest(
            context,
            handle,
            code,
            value!,
            '${l10n.write} · $name · $claimed',
          )) {
        return;
      }
      if (!context.mounted ||
          !active() ||
          mode != ref.read(controlModeProvider)) {
        return;
      }
      final lock = ref.read(busyProvider((handle, code)).notifier);
      if (lock.state) return;
      lock.state = true;
      final log = ref.read(historyProvider(handle).notifier);
      void record(String text) {
        if (!log.mounted) return;
        final time = DateTime.now().toIso8601String().substring(11, 19);
        log.state = [
          '$time  ${write ? l10n.write : l10n.advancedVcpRead}  0x${hex(code)}  ${write ? value : ""}  $text',
          ...log.state.take(99),
        ];
      }

      busy.value = true;
      final codeLabel = '0x${hex(code)}';
      try {
        final String message;
        if (write) {
          final int target = value!;
          final feedback = await ref.read(writeVcpProvider)(
            handle,
            code,
            target,
            maximum: maximum,
          );
          final sentMessage = l10n.advancedVcpWriteResult(
            codeLabel,
            _formatValue(target),
          );
          message = !context.mounted
              ? sentMessage
              : '$sentMessage · ${vcpWriteFeedback(t, feedback)}';
        } else {
          final reading = await ref.refresh(readingProvider!.future);
          message = l10n.advancedVcpReadResult(
            codeLabel,
            _formatValue(reading.currentValue),
            _formatValue(reading.maximumValue),
            reading.codeType,
          );
        }
        if (context.mounted && write) lastWrite.value = code;
        record(message);
        if (context.mounted) result.value = message;
      } catch (failure) {
        record(failure.toString());
        if (context.mounted) {
          error.value = l10n.advancedVcpRequestFailed(failure.toString());
        }
      } finally {
        if (lock.mounted) lock.state = false;
        if (context.mounted) busy.value = false;
      }
    }

    return SoftGroup(
      title: l10n.advancedVcp,
      initiallyExpanded: initiallyExpanded,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(l10n.advancedVcpDescription),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: 112,
                    child: FieldLabel(
                      label: l10n.advancedVcpCode,
                      child: TextBox(
                        key: const ValueKey('advanced-vcp-code'),
                        controller: codeInput,
                        onChanged: saveDraft,
                        onSubmitted: (_) {
                          if (canRead && !locked) execute(write: false);
                        },
                        placeholder: '0x10',
                        enabled: !busy.value,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 132,
                    child: FieldLabel(
                      label: l10n.advancedVcpValue,
                      child: TextBox(
                        key: const ValueKey('advanced-vcp-value'),
                        controller: valueInput,
                        onChanged: saveDraft,
                        placeholder: '50 / 0x32',
                        enabled: !busy.value,
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: busy.value || locked || !canRead
                        ? null
                        : () => execute(write: false),
                    child: Text(l10n.advancedVcpRead),
                  ),
                  Button(
                    onPressed:
                        busy.value || locked || !canWrite || !allowedValue
                        ? null
                        : () => execute(write: true),
                    child: Text(l10n.write),
                  ),
                ],
              ),
              if (codeInput.text.trim().isNotEmpty && selected == null)
                Text(l10n.advancedVcpInvalidCode),
              if (valueInput.text.trim().isNotEmpty && !validValue)
                Text(l10n.advancedVcpInvalidValue),
              if (validValue && !allowedValue)
                Text(t('当前模式不允许该值', 'Value unavailable in this mode')),
              if (access != null)
                Text('$name · ${context.permission(access)} · $claimed'),
              if (busy.value) const ProgressBar(),
              if (error.value case final message?)
                InfoBar(severity: InfoBarSeverity.error, title: Text(message)),
              if (result.value case final message?)
                Semantics(liveRegion: true, child: Text(message)),
              if (result.value != null)
                Button(
                  onPressed: () =>
                      Clipboard.setData(ClipboardData(text: result.value!)),
                  child: Text(t('复制结果', 'Copy result')),
                ),
              if (lastWrite.value != null &&
                  lastWrite.value == selected &&
                  canRead)
                Button(
                  onPressed: locked ? null : () => execute(write: false),
                  child: Text(t('读取验证', 'Read back')),
                ),
              if (history.isNotEmpty)
                SoftGroup(
                  title: t("会话记录", "History"),
                  children: [
                    for (final row in history) Text(row),
                    Button(
                      onPressed: () => ref.invalidate(historyProvider(handle)),
                      child: Text(t('清空记录', 'Clear history')),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

String _formatValue(int value) => '$value (0x${hex(value)})';
