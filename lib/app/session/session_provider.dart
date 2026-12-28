import "package:hooks_riverpod/hooks_riverpod.dart";

import "fake_session_controller.dart";

final sessionProvider = Provider<FakeSessionController>((ref) {
  final session = FakeSessionController();
  ref.onDispose(session.dispose);
  return session;
});
