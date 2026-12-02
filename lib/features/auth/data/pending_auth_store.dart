import "dart:async";
import "dart:convert";
import "package:app_links/app_links.dart";
import "pkce_generator.dart";
import "secure_key_value_storage.dart";

class PendingAuth {
  const PendingAuth({required this.verifier, required this.state, required this.createdAt, required this.revision});

  final String verifier;
  final String state;
  final DateTime createdAt;
  final int revision;

  Map<String, dynamic> toJson() => {
    "verifier": verifier,
    "state": state,
    "createdAt": createdAt.toUtc().toIso8601String(),
    "revision": revision,
  };

  static PendingAuth? tryFromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final verifier = map["verifier"];
      final state = map["state"];
      final createdAt = map["createdAt"];
      final revision = map["revision"];

      if (verifier is! String || state is! String || createdAt is! String || revision is! int) {
        return null;
      }

      return PendingAuth(verifier: verifier, state: state, createdAt: DateTime.parse(createdAt), revision: revision);
    } on Exception {
      return null;
    }
  }

  @override
  String toString() => "PendingAuth(state: $state, createdAt: $createdAt, revision: $revision, verifier: [REDACTED])";
}

class PendingAuthBeginResult {
  const PendingAuthBeginResult({required this.codeChallenge, required this.state, required this.revision});

  final String codeChallenge;
  final String state;
  final int revision;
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
      final existing = await _readUnlocked();
      final nextRevision = (existing?.revision ?? 0) + 1;

      final pkce = PkceGenerator.generatePkce();
      final state = PkceGenerator.generateState();

      final pending = PendingAuth(
        verifier: pkce.codeVerifier,
        state: state,
        createdAt: _clock().toUtc(),
        revision: nextRevision,
      );

      await _storage.write(storageKey, jsonEncode(pending.toJson()));

      return PendingAuthBeginResult(codeChallenge: pkce.codeChallenge, state: state, revision: nextRevision);
    });
  }

  Future<PendingAuth?> read() => _synchronized(_readUnlocked);

  Future<PendingAuth?> _readUnlocked() async {
    final raw = await _storage.read(storageKey);
    return PendingAuth.tryFromJsonString(raw);
  }

  Future<void> clear({int? expectedRevision}) {
    return _synchronized(() async {
      if (expectedRevision != null) {
        final current = await _readUnlocked();
        if (current == null || current.revision != expectedRevision) {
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
