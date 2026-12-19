import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/l10n/app_localizations.dart';
import 'package:monitor_toolbox/src/providers.dart';
import 'package:monitor_toolbox/src/widgets/control_tiles.dart';
import 'package:monitor_toolbox/src/widgets/soft_group.dart';

class MonitorInformation extends ConsumerWidget {
  const MonitorInformation(
    this.handle,
    this.logicalHandle, {
    super.key,
    this.protocol = false,
  });

  final bool protocol;
  final int handle;
  final int logicalHandle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final edid = ref.watch(monitorEdidProvider(logicalHandle));
    final capabilities = ref.watch(monitorCapabilitiesProvider(handle));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (!protocol) ...[
          StaticTextListTile(
            l10n.manufacturerName,
            edid,
            (value) => value.manufacturerName,
          ),
          StaticTextListTile(
            l10n.productCode,
            edid,
            (value) => value.productCode,
          ),
          StaticTextListTile(
            l10n.serialNumber,
            edid,
            (value) => value.serialNumber,
          ),
          StaticTextListTile(
            l10n.edidVersion,
            edid,
            (value) => value.edidVersion,
          ),
          StaticTextListTile(
            l10n.mccsCompliance,
            capabilities,
            (value) => value.mccsVersion,
          ),
          CurrentTimingTile(handle),
          SoftGroup(
            title: l10n.displayIdentification,
            children: [
              StaticTextListTile(
                l10n.manufactured,
                edid,
                (value) => value.manufactured,
              ),
              StaticTextListTile(
                l10n.inputType,
                edid,
                (value) => value.inputType,
              ),
              StaticTextListTile(
                l10n.preferredTiming,
                edid,
                (value) => value.preferredTiming,
              ),
              StaticTextListTile(
                l10n.extensionBlocks,
                edid,
                (value) => value.extensionBlocks.toString(),
              ),
            ],
          ),
        ] else
          SoftGroup(
            initiallyExpanded: true,
            title: l10n.commandInterface,
            children: [
              StaticTextListTile(
                'DDC/CI',
                capabilities,
                (_) => l10n.ddcciSupported,
              ),
              SupportedVcpCodesTile(capabilities),
              _ProtocolText(
                l10n.capabilitiesString,
                capabilities.whenData((value) => value.rawString),
              ),
              _ProtocolText(
                l10n.rawData,
                edid.whenData((value) => value?.rawData),
              ),
            ],
          ),
      ],
    );
  }
}

class _ProtocolText extends HookWidget {
  const _ProtocolText(this.title, this.data);

  final String title;
  final AsyncValue<String?> data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final copied = useState<String?>(null);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: InfoLabel(
        label: title,
        child: data.when(
          loading: () => const ProgressBar(),
          error: (error, _) => Text(l10n.unavailable),
          data: (value) {
            if (value == null || value.isEmpty) {
              return Text(l10n.noDataAvailable);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(value, style: const TextStyle(fontFamily: 'Consolas')),
                Button(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: value));
                    if (context.mounted) copied.value = value;
                  },
                  child: Text(
                    copied.value == value
                        ? l10n.protocolDataCopied
                        : l10n.copyProtocolData,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
