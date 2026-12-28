import "package:flutter/foundation.dart";

abstract interface class SessionState implements Listenable {
  bool get isSignedIn;
  bool get isRestoring;
}
