import "package:flutter/foundation.dart";

import "session_state.dart";

class FakeSessionController extends ChangeNotifier implements SessionState {
  FakeSessionController({bool isSignedIn = false, bool isRestoring = false})
    : _isSignedIn = isSignedIn,
      _isRestoring = isRestoring;

  bool _isSignedIn;
  bool _isRestoring;

  @override
  bool get isSignedIn => _isSignedIn;

  @override
  bool get isRestoring => _isRestoring;

  void setSignedInForDevelopment({required bool value}) {
    if (_isSignedIn == value) return;
    _isSignedIn = value;
    notifyListeners();
  }

  void setRestoringForDevelopment({required bool value}) {
    if (_isRestoring == value) return;
    _isRestoring = value;
    notifyListeners();
  }
}
