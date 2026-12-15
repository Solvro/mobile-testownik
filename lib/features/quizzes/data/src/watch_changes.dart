/// Emits the current value immediately on listen, then again after every change.
/// Mirrors ObjectBox's `watch(triggerImmediately: true)`.
Stream<T> watchChanges<T>(Stream<void> changes, T Function() read) {
  return Stream.multi((controller) {
    final subscription = changes.listen((_) => controller.add(read()), onDone: controller.close);
    controller
      ..onCancel = subscription.cancel
      ..add(read());
  });
}
