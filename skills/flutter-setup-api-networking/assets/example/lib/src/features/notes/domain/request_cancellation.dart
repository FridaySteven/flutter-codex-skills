/// A one-shot request cancellation signal with detachable listeners.
final class RequestCancellation {
  final _listeners = <void Function()>{};
  bool _isCancelled = false;

  bool get isCancelled => _isCancelled;

  void Function() listen(void Function() onCancel) {
    if (_isCancelled) {
      onCancel();
      return () {};
    }
    _listeners.add(onCancel);
    return () => _listeners.remove(onCancel);
  }

  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    final listeners = _listeners.toList();
    _listeners.clear();
    for (final listener in listeners) {
      listener();
    }
  }
}
