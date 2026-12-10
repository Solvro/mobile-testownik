import "dart:async";
import "dart:convert";
import "package:app_links/app_links.dart";
import "pkce_generator.dart";
import "secure_key_value_storage.dart";

class PendingAuth {
  const PendingAuth({required this.verifier, required this.state, required this.createdAt});

  final String verifier;
  final String state;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    "verifier": verifier,
    "state": state,
    "createdAt": createdAt.toUtc().toIso8601String(),
  };

  static PendingAuth? tryFromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final Object? map;
    try {
      map = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (map is! Map<String, dynamic>) return null;
    final verifier = map["verifier"];
    final state = map["state"];
    final createdAtRaw = map["createdAt"];

    if (verifier is! String || state is! String || createdAtRaw is! String) {
      return null;
    }
    final createdAt = DateTime.tryParse(createdAtRaw);
    if (createdAt == null) return null;

    return PendingAuth(verifier: verifier, state: state, createdAt: createdAt);
  }

  @override
  String toString() => "PendingAuth(state: $state, createdAt: $createdAt, verifier: [REDACTED])";
}

class PendingAuthBeginResult {
  const PendingAuthBeginResult({required this.codeChallenge, required this.state});

  final String codeChallenge;
  final String state;
}

class PendingAuthStore {
  PendingAuthStore({required SecureKeyValueStorage storage, AppLinks? appLinks, DateTime Function()? clock})
    : _storage = storage,
      _appLinks = appLinks ?? AppLinks(),
      _clock = clock ?? DateTime.now;

  static const storageKey = "testownik.oauth.v1";
  static const expectedScheme = "testownik";
  static const expectedHost = "auth";

  final SecureKeyValueStorage _storage;
  final AppLinks _appLinks;
  final DateTime Function() _clock;

  Future<void> _opChain = Future.value();

  Future<T> _synchronized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _opChain = _opChain.then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<PendingAuthBeginResult> begin() {
    return _synchronized(() async {
      final pkce = PkceGenerator.generatePkce();
      final state = PkceGenerator.generateState();

      final pending = PendingAuth(
        verifier: pkce.codeVerifier,
        state: state,
        createdAt: _clock().toUtc(),
      );

      await _storage.write(storageKey, jsonEncode(pending.toJson()));

      return PendingAuthBeginResult(codeChallenge: pkce.codeChallenge, state: state);
    });
  }

  Future<PendingAuth?> read() => _synchronized(_readUnlocked);

  Future<PendingAuth?> _readUnlocked() async {
    final raw = await _storage.read(storageKey);
    return PendingAuth.tryFromJsonString(raw);
  }

  Future<void> clear({String? expectedState}) {
    return _synchronized(() async {
      if (expectedState != null) {
        final current = await _readUnlocked();
        if (current == null || current.state != expectedState) {
          return;
        }
      }
      await _storage.delete(storageKey);
    });
  }

  Stream<Uri> get authRedirects async* {
    Uri? initial;
    try {
      initial = await _appLinks.getInitialLink();
    } on Exception {
      initial = null;
    }

    if (initial != null && isAuthCallbackUri(initial)) {
      yield initial;
    }

    await for (final uri in _appLinks.uriLinkStream) {
      if (!isAuthCallbackUri(uri)) continue;
      if (initial != null && uri == initial) {
        initial = null;
        continue;
      }
      yield uri;
    }
  }

  static bool isAuthCallbackUri(Uri uri) {
    return uri.scheme == expectedScheme && uri.host == expectedHost;
  }
}
