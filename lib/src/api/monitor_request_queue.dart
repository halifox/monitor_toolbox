/// Runs one DDC/CI request at a time per physical monitor. A failed request
/// completes its own future without preventing the next request from running.
class MonitorRequestQueues {
  final _queues = <int, Future<void>>{};
  final _closing = <int>{};

  Future<T> run<T>(int handle, Future<T> Function() request) {
    if (_closing.contains(handle)) {
      return Future.error(StateError('Physical monitor is closing'));
    }

    final result = (_queues[handle] ?? Future<void>.value()).then(
      (_) => request(),
    );
    final tail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    _queues[handle] = tail;
    tail.then((_) {
      if (identical(_queues[handle], tail)) _queues.remove(handle);
    });
    return result;
  }

  Future<void> close(int handle, void Function() release) async {
    if (!_closing.add(handle)) return;
    try {
      await _queues[handle];
      release();
    } finally {
      _closing.remove(handle);
    }
  }
}
