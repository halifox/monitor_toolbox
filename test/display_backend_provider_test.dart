import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/src/backend/display_backend.dart';
import 'package:monitor_toolbox/src/providers.dart';

void main() {
  test('the unified backend provider selects Windows', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final backend = container.read(displayBackendProvider);
    expect(backend.kind, BackendKind.windows);
  });
}
