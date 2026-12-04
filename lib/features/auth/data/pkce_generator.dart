import "dart:convert";
import "dart:math";
import "package:crypto/crypto.dart";

class PkcePair {
  const PkcePair({required this.codeVerifier, required this.codeChallenge});

  final String codeVerifier;
  final String codeChallenge;

  @override
  String toString() => "PkcePair(codeVerifier: [REDACTED], codeChallenge: $codeChallenge)";
}

abstract final class PkceGenerator {

  static PkcePair generatePkce({int byteLength = 32, Random? random}) {
    final verifier = _randomBase64Url(byteLength, random);
    return PkcePair(
      codeVerifier: verifier,
      codeChallenge: computeS256Challenge(verifier),
    );
  }

  static String computeS256Challenge(String verifier) {
    final bytes = ascii.encode(verifier);
    final digest = sha256.convert(bytes);
    return base64UrlEncode(digest.bytes).replaceAll("=", "");
  }

  static String generateState({int byteLength = 32, Random? random}) {
    return _randomBase64Url(byteLength, random);
  }

  static String _randomBase64Url(int byteLength, Random? random) {
    final rng = random ?? Random.secure();
    final bytes = List<int>.generate(byteLength, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes).replaceAll("=", "");
  }
}
