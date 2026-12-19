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
    final codeInput = useTextEditingController();
    final valueInput = useTextEditingController();
    final busy = useState(false);
    final result = useState<String?>(null);
    final error = useState<String?>(null);

    Future<void> execute({required bool write}) async {
      if (busy.value) return;

      error.value = null;
      result.value = null;

      final input = codeInput.text.trim().replaceFirst(
        RegExp(r'^0x', caseSensitive: false),
        '',
      );
      final code = RegExp(r'^[0-9a-fA-F]{1,2}$').hasMatch(input)
          ? int.parse(input, radix: 16)
          : null;
      if (code == null) {
        error.value = l10n.advancedVcpInvalidCode;
        return;
      }

      final value = int.tryParse(valueInput.text.trim());
      if (write && (value == null || value < 0 || value > 0xFFFF)) {
        error.value = l10n.advancedVcpInvalidValue;
        return;
      }

      busy.value = true;
      final diagnostic = ref.read(diagnosticVcpProvider);
      final codeLabel = '0x${hex(code)}';
      try {
        final String message;
        if (write) {
          await diagnostic.write(handle, code, value!);
          message = l10n.advancedVcpWriteResult(codeLabel, _formatValue(value));
        } else {
          final reading = await diagnostic.read(handle, code);
          message = l10n.advancedVcpReadResult(
            codeLabel,
            _formatValue(reading.currentValue),
            _formatValue(reading.maximumValue),
            reading.codeType,
          );
        }
        if (context.mounted) result.value = message;
      } catch (failure) {
        if (context.mounted) {
          error.value = l10n.advancedVcpRequestFailed(failure.toString());
        }
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    return SoftGroup(
      title: l10n.advancedVcp,
      initiallyExpanded: initiallyExpanded,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(l10n.advancedVcpDescription),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: 156,
                    child: InfoLabel(
                      label: l10n.advancedVcpCode,
                      child: TextBox(
                        key: const ValueKey('advanced-vcp-code'),
                        controller: codeInput,
                        placeholder: '0x10',
                        enabled: !busy.value,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 188,
                    child: InfoLabel(
                      label: l10n.advancedVcpValue,
                      child: TextBox(
                        key: const ValueKey('advanced-vcp-value'),
                        controller: valueInput,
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
                  Button(
                    onPressed: busy.value ? null : () => execute(write: false),
                    child: Text(l10n.advancedVcpRead),
                  ),
                  Button(
                    onPressed: busy.value ? null : () => execute(write: true),
                    child: Text(l10n.write),
                  ),
                ],
              ),
              if (busy.value) const ProgressBar(),
              if (error.value case final message?)
                InfoBar(title: Text(message), severity: InfoBarSeverity.error),
              if (result.value case final message?)
                Semantics(liveRegion: true, child: Text(message)),
            ],
          ),
        ),
      ],
    );
  }
}

String _formatValue(int value) => '$value (0x${hex(value)})';
