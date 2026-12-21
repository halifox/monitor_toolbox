import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../backend/display_backend.dart';
import '../domain/diagnostic_report.dart' as report;
import '../domain/display_profile.dart';
import '../diagnostics/diagnostic_runner.dart';
import '../providers.dart';
import '../providers/settings_provider.dart';
import '../providers/profile_providers.dart';
import '../report/report_exporter.dart';
import 'screen_test_view.dart';

class ToolboxShell extends HookConsumerWidget {
  const ToolboxShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = useState(0);
    final deviceIndex = useState(0);
    final devices = ref.watch(displayBackendProvider).enumerateDevices();
    return FutureBuilder<List<DisplayDevice>>(
      future: devices,
      builder: (context, snapshot) {
        final items = snapshot.data ?? const <DisplayDevice>[];
        final device = items.isEmpty
            ? null
            : items[deviceIndex.value.clamp(0, items.length - 1)];
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(
              LogicalKeyboardKey.digit1,
              control: true,
            ): () =>
                selected.value = 0,
            const SingleActivator(
              LogicalKeyboardKey.digit2,
              control: true,
            ): () =>
                selected.value = 1,
            const SingleActivator(
              LogicalKeyboardKey.digit3,
              control: true,
            ): () =>
                selected.value = 2,
            const SingleActivator(
              LogicalKeyboardKey.digit4,
              control: true,
            ): () =>
                selected.value = 3,
            const SingleActivator(
              LogicalKeyboardKey.digit5,
              control: true,
            ): () =>
                selected.value = 4,
            const SingleActivator(
              LogicalKeyboardKey.digit6,
              control: true,
            ): () =>
                selected.value = 5,
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              appBar: AppBar(
                title: const Text('Monitor Toolbox'),
                actions: [
                  if (device != null) Chip(label: Text(device.displayName)),
                  const SizedBox(width: 12),
                ],
              ),
              body: Row(
                children: [
                  SizedBox(
                    width: 260,
                    child: Material(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      child: ListView(
                        padding: const EdgeInsets.all(12),
                        children: [
                          Text(
                            'Displays',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          if (snapshot.hasError)
                            ListTile(
                              leading: const Icon(Icons.error_outline),
                              title: const Text('Unable to enumerate displays'),
                              subtitle: Text('${snapshot.error}'),
                            )
                          else if (items.isEmpty)
                            const ListTile(
                              leading: Icon(
                                Icons.desktop_access_disabled_outlined,
                              ),
                              title: Text('No displays found'),
                            )
                          else
                            for (var index = 0; index < items.length; index++)
                              ListTile(
                                selected: index == deviceIndex.value,
                                leading: const Icon(Icons.monitor_outlined),
                                title: Text(items[index].displayName),
                                subtitle: Text(items[index].connection.name),
                                onTap: () => deviceIndex.value = index,
                              ),
                          const Divider(height: 28),
                          NavigationRail(
                            extended: true,
                            selectedIndex: selected.value,
                            onDestinationSelected: (value) =>
                                selected.value = value,
                            destinations: const [
                              NavigationRailDestination(
                                icon: Icon(Icons.dashboard_outlined),
                                label: Text('Overview'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.tune),
                                label: Text('Adjust'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.palette_outlined),
                                label: Text('Screen tests'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.assignment_outlined),
                                label: Text('Diagnostics'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.bookmark_outline),
                                label: Text('Profiles'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.settings_outlined),
                                label: Text('Settings'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: _ShellContent(
                      index: selected.value,
                      device: device,
                      ref: ref,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ShellContent extends StatelessWidget {
  const _ShellContent({
    required this.index,
    required this.device,
    required this.ref,
  });
  final int index;
  final DisplayDevice? device;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: switch (index) {
      1 => _AdjustPage(device: device),
      2 => const ScreenTestView(),
      3 => _DiagnosticPage(device: device),
      4 => _ProfilesPage(ref: ref),
      5 => _SettingsPage(ref: ref),
      _ => _OverviewPage(device: device),
    },
  );
}

class _OverviewPage extends StatelessWidget {
  const _OverviewPage({required this.device});
  final DisplayDevice? device;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Overview', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 16),
      if (device == null) const Text('Select a display to begin.'),
      if (device != null)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              '${device!.displayName}\nConnection: ${device!.connection.name}\nBackend: ${device!.backend.name}',
            ),
          ),
        ),
    ],
  );
}

class _AdjustPage extends HookConsumerWidget {
  const _AdjustPage({required this.device});
  final DisplayDevice? device;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (device == null) {
      return const Text('Select a display.');
    }
    final backend = ref.watch(displayBackendProvider);
    return FutureBuilder<List<int>>(
      future: Future.wait([
        backend.readFeature(device!, 0x10).then((value) => value.currentValue),
        backend.readFeature(device!, 0x12).then((value) => value.currentValue),
      ]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final values = snapshot.data!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Adjust', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(device!.displayName),
            const SizedBox(height: 24),
            _FeatureSlider(
              label: 'Brightness',
              value: values[0].toDouble(),
              onChanged: (value) =>
                  backend.writeFeature(device!, 0x10, value.round()),
            ),
            _FeatureSlider(
              label: 'Contrast',
              value: values[1].toDouble(),
              onChanged: (value) =>
                  backend.writeFeature(device!, 0x12, value.round()),
            ),
          ],
        );
      },
    );
  }
}

class _FeatureSlider extends HookWidget {
  const _FeatureSlider({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final double value;
  final Future<DisplayOperationResult> Function(double value) onChanged;

  @override
  Widget build(BuildContext context) {
    final current = useState(value);
    final status = useState('');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Text('${current.value.round()}'),
          ],
        ),
        Slider(
          min: 0,
          max: 100,
          value: current.value.clamp(0, 100),
          onChanged: (next) => current.value = next,
          onChangeEnd: (next) async {
            final result = await onChanged(next);
            status.value = result.message;
            if (result.actualValue != null) {
              current.value = result.actualValue!.toDouble();
            }
          },
        ),
        if (status.value.isNotEmpty) Text(status.value),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _DiagnosticPage extends StatelessWidget {
  const _DiagnosticPage({required this.device});
  final DisplayDevice? device;
  @override
  Widget build(BuildContext context) {
    final exporter = const ReportExporter();
    if (device == null) {
      return const Text('Select a display.');
    }
    return FutureBuilder<report.DiagnosticReport>(
      future: DiagnosticRunner(
        ProviderScope.containerOf(context).read(displayBackendProvider),
      ).run(device!),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final diagnostic = snapshot.data!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Diagnostics',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            Text(diagnostic.toText()),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Clipboard.setData(
                ClipboardData(text: exporter.json(diagnostic)),
              ),
              icon: const Icon(Icons.copy),
              label: const Text('Copy JSON report'),
            ),
          ],
        );
      },
    );
  }
}

class _SettingsPage extends StatelessWidget {
  const _SettingsPage({required this.ref});
  final WidgetRef ref;
  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(toolboxSettingsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Settings', style: Theme.of(context).textTheme.headlineMedium),
        SwitchListTile(
          title: const Text('Read back after writes'),
          value: settings.autoReadAfterWrite,
          onChanged: (value) => ref
              .read(toolboxSettingsProvider.notifier)
              .update((current) => current.copyWith(autoReadAfterWrite: value)),
        ),
        SwitchListTile(
          title: const Text('Simulation preview mode'),
          value: settings.simulationMode,
          onChanged: (value) => ref
              .read(toolboxSettingsProvider.notifier)
              .update((current) => current.copyWith(simulationMode: value)),
        ),
      ],
    );
  }
}

class _ProfilesPage extends ConsumerWidget {
  const _ProfilesPage({required this.ref});
  final WidgetRef ref;

  @override
  Widget build(BuildContext context, WidgetRef _) {
    final profiles = ref.watch(profilesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Profiles', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => ref
              .read(profilesProvider.notifier)
              .saveProfile(
                DisplayProfile(
                  id: 'profile-${DateTime.now().microsecondsSinceEpoch}',
                  name: 'New profile',
                  version: 1,
                  features: const {0x10: 70, 0x12: 70},
                ),
              ),
          icon: const Icon(Icons.add),
          label: const Text('New profile'),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: profiles.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Text('Profile storage failed: $error'),
            data: (items) => ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return ListTile(
                  title: Text(item.name),
                  subtitle: Text(
                    '${item.features.length} controls · ${item.mode}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Delete profile',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => ref
                        .read(profilesProvider.notifier)
                        .deleteProfile(item.id),
                  ),
                  onTap: () => ref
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
