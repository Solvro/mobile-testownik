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

class PkceGenerator {
  static const _unreservedChars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~";

  static PkcePair generatePkce({int verifierLength = 64, Random? random}) {
    if (verifierLength < 43 || verifierLength > 128) {
      throw ArgumentError.value(
        verifierLength,
        "verifierLength",
        "RFC 7636 requires code_verifier length between 43 and 128 characters.",
      );
    }

    final rng = random ?? Random.secure();
    final verifier = List.generate(
      verifierLength,
      (_) => _unreservedChars[rng.nextInt(_unreservedChars.length)],
    ).join();

    return PkcePair(codeVerifier: verifier, codeChallenge: computeS256Challenge(verifier));
  }

  static String computeS256Challenge(String verifier) {
    final bytes = ascii.encode(verifier);
    final digest = sha256.convert(bytes);
    return base64UrlEncode(digest.bytes).replaceAll("=", "");
  }

  static String generateState({int byteLength = 32, Random? random}) {
    if (byteLength < 16) {
      throw ArgumentError.value(
        byteLength,
        "byteLength",
        "State must contain at least 128 bits (16 bytes) of entropy.",
      );
    }
    final rng = random ?? Random.secure();
    final bytes = List<int>.generate(byteLength, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes).replaceAll("=", "");
  }
}
