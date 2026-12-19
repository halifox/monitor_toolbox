import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:monitor_toolbox/l10n/app_localizations.dart';
import 'package:monitor_toolbox/src/widgets/advanced_vcp_panel.dart';
import 'package:monitor_toolbox/src/widgets/monitor_controls.dart';
import 'package:monitor_toolbox/src/widgets/monitor_information.dart';

class MonitorPage extends HookWidget {
  const MonitorPage(
    this.handle,
    this.logicalHandle, {
    super.key,
    this.initialSection = 0,
    this.onSectionChanged,
  });

  final int handle;
  final int logicalHandle;
  final int initialSection;
  final ValueChanged<int>? onSectionChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sections = useMemoized(
      () => TabViewController(
        initialIndex: initialSection,
        initialTabs: [
          Tab(
            text: Text(
              l10n.monitorControlsTab,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            body: _scroll(MonitorControls(handle)),
          ),
          Tab(
            text: Text(
              l10n.monitorInformationTab,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            body: _scroll(MonitorInformation(handle, logicalHandle)),
          ),
          Tab(
            text: Text(
              l10n.monitorDiagnosticsTab,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            body: _scroll(AdvancedVcpPanel(handle, initiallyExpanded: true)),
          ),
        ],
      ),
      [handle, logicalHandle, l10n],
    );
    useEffect(() => sections.dispose, [sections]);

    return TabView(
      controller: sections,
      onChanged: onSectionChanged,
      closeButtonVisibility: CloseButtonVisibilityMode.never,
    );
  }

  Widget _scroll(Widget content) =>
      SingleChildScrollView(padding: const EdgeInsets.all(12), child: content);
}
