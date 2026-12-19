import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/api/monitor_request_queue.dart';

void main() {
  test(
    'serializes each monitor but allows another monitor to proceed',
    () async {
      final queues = MonitorRequestQueues();
      final gate = Completer<void>();
      final events = <String>[];
      final first = queues.run(1, () async {
        events.add('first');
        await gate.future;
        throw StateError('monitor rejected command');
      });
      final failure = expectLater(first, throwsStateError);
      final next = queues.run(1, () async => events.add('next'));
      await queues.run(2, () async => events.add('other monitor'));
      expect(events, ['first', 'other monitor']);
      gate.complete();
      await failure;
      await next;
      expect(events, ['first', 'other monitor', 'next']);
    },
  );

  test('drains requests before releasing a physical handle', () async {
    final queues = MonitorRequestQueues();
    final gate = Completer<void>();
    final active = queues.run(1, () => gate.future);
    var released = false;
    final closing = queues.close(1, () => released = true);
    await expectLater(queues.run(1, () async {}), throwsStateError);
    expect(released, isFalse);
    gate.complete();
    await active;
    await closing;
    expect(released, isTrue);
  });
}
