import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:pointycastle/export.dart';

/// Helper cryptographique pour l'authentification biométrique.
/// Utilise ECDSA P-256 (secp256r1 / prime256v1) avec SHA-256 (RFC 5480 / RFC 6979)
/// selon la spécification Swagger Crone API : "Clé publique ECDSA P-256 du device (Base64)"
class BiometricCryptoHelper {
  BiometricCryptoHelper._();

  static final ECDomainParameters _domainParams = ECDomainParameters('secp256r1');

  /// Génère une paire de clés ECDSA P-256 (secp256r1)
  static AsymmetricKeyPair<PublicKey, PrivateKey> generateEcKeyPair() {
    final secureRandom = _getSecureRandom();
    final keyGen = ECKeyGenerator()
      ..init(
        ParametersWithRandom(
          ECKeyGeneratorParameters(_domainParams),
          secureRandom,
        ),
      );

    return keyGen.generateKeyPair();
  }

  static SecureRandom _getSecureRandom() {
    final secureRandom = FortunaRandom();
    final random = Random.secure();
    final seeds = <int>[];
    for (int i = 0; i < 32; i++) {
      seeds.add(random.nextInt(256));
    }
    secureRandom.seed(KeyParameter(Uint8List.fromList(seeds)));
    return secureRandom;
  }

  /// Encode ECPublicKey en format standard X.509 SubjectPublicKeyInfo DER Base64 (124 caractères)
  /// Compatible avec Java KeyFactory.getInstance("EC").generatePublic(new X509EncodedKeySpec(...))
  static String encodePublicKeyToX509Base64(ECPublicKey publicKey) {
    final q = publicKey.Q!;
    final xBytes = _bigIntToFixedBytes(q.x!.toBigInteger()!, 32);
    final yBytes = _bigIntToFixedBytes(q.y!.toBigInteger()!, 32);

    // ASN.1 SubjectPublicKeyInfo for EC secp256r1 (RFC 5480):
    // SEQUENCE (91 bytes) {
    //   SEQUENCE (19 bytes) {
    //     OID 1.2.840.10045.2.1 (id-ecPublicKey)
    //     OID 1.2.840.10045.3.1.7 (secp256r1)
    //   }
    //   BIT STRING (66 bytes: 0x00 unused bits, 0x04 uncompressed, 32-byte X, 32-byte Y)
    // }
    final header = Uint8List.fromList([
      0x30, 0x59, // SEQUENCE length 89 (0x59)
      0x30, 0x13, // SEQUENCE length 19 (0x13) - AlgorithmIdentifier
      0x06, 0x07, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x02, 0x01, // OID 1.2.840.10045.2.1
      0x06, 0x08, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x03, 0x01, 0x07, // OID 1.2.840.10045.3.1.7
      0x03, 0x42, // BIT STRING length 66 (0x42)
      0x00, // 0 unused bits
      0x04, // Uncompressed point indicator
    ]);

    final result = Uint8List(header.length + 64);
    result.setRange(0, header.length, header);
    result.setRange(header.length, header.length + 32, xBytes);
    result.setRange(header.length + 32, header.length + 64, yBytes);

    return base64.encode(result);
  }

  /// Encode ECPrivateKey en Base64 pour stockage sécurisé local
  static String encodePrivateKeyToBase64(ECPrivateKey privateKey) {
    final dHex = privateKey.d!.toRadixString(16);
    return base64.encode(utf8.encode(jsonEncode({'d': dHex, 'curve': 'secp256r1'})));
  }

  /// Décode ECPrivateKey depuis la chaîne Base64 sauvegardée
  static ECPrivateKey? decodePrivateKeyFromBase64(String base64Str) {
    try {
      final jsonStr = utf8.decode(base64.decode(base64Str));
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      final d = BigInt.parse(map['d'] as String, radix: 16);
      return ECPrivateKey(d, _domainParams);
    } catch (e) {
      debugPrint('[BiometricCryptoHelper] Erreur décodage clé privée: $e');
      return null;
    }
  }

  /// Décode ECPublicKey depuis X.509 DER Base64
  static ECPublicKey? decodePublicKeyFromX509Base64(String x509Base64) {
    try {
      final bytes = base64.decode(x509Base64);
      if (bytes.length < 91) return null;
      final xBytes = bytes.sublist(bytes.length - 64, bytes.length - 32);
      final yBytes = bytes.sublist(bytes.length - 32, bytes.length);
      final x = _bytesToBigInt(xBytes);
      final y = _bytesToBigInt(yBytes);
      final point = _domainParams.curve.createPoint(x, y);
      return ECPublicKey(point, _domainParams);
    } catch (e) {
      debugPrint('[BiometricCryptoHelper] Erreur décodage clé publique: $e');
      return null;
    }
  }

  /// Signe une chaîne challenge avec ECDSA SHA-256 et retourne la signature ASN.1 DER en Base64
  static String signChallengeBase64({
    required String challenge,
    required ECPrivateKey privateKey,
  }) {
    final dataToSign = Uint8List.fromList(utf8.encode(challenge));
    final signer = ECDSASigner(SHA256Digest(), HMac(SHA256Digest(), 64)); // RFC 6979
    signer.init(true, PrivateKeyParameter<ECPrivateKey>(privateKey));
    final sig = signer.generateSignature(dataToSign) as ECSignature;

    final derSig = _encodeDerSequence([
      _encodeDerInteger(sig.r),
      _encodeDerInteger(sig.s),
    ]);
    return base64.encode(derSig);
  }

  /// Signe les octets bruts décodés du challenge (si base64url)
  static String? signChallengeRawBytesBase64({
    required String challenge,
    required ECPrivateKey privateKey,
  }) {
    try {
      var normalized = challenge.replaceAll('-', '+').replaceAll('_', '/');
      while (normalized.length % 4 != 0) {
        normalized += '=';
      }
      final rawBytes = Uint8List.fromList(base64.decode(normalized));
      final signer = ECDSASigner(SHA256Digest(), HMac(SHA256Digest(), 64));
      signer.init(true, PrivateKeyParameter<ECPrivateKey>(privateKey));
      final sig = signer.generateSignature(rawBytes) as ECSignature;

      final derSig = _encodeDerSequence([
        _encodeDerInteger(sig.r),
        _encodeDerInteger(sig.s),
      ]);
      return base64.encode(derSig);
    } catch (_) {
      return null;
    }
  }

  /// Vérifie la signature ASN.1 DER d'un challenge
  static bool verifySignature({
    required String challenge,
    required String signatureBase64,
    required ECPublicKey publicKey,
  }) {
    try {
      final dataToVerify = Uint8List.fromList(utf8.encode(challenge));
      final sigBytes = base64.decode(signatureBase64);
      final ecSig = _decodeDerEcdsaSignature(sigBytes);
      if (ecSig == null) return false;

      final verifier = ECDSASigner(SHA256Digest(), HMac(SHA256Digest(), 64));
      verifier.init(false, PublicKeyParameter<ECPublicKey>(publicKey));
      return verifier.verifySignature(dataToVerify, ecSig);
    } catch (e) {
      debugPrint('[BiometricCryptoHelper] Erreur vérification: $e');
      return false;
    }
  }

  // ── ASN.1 DER Encoding & Decoding Helpers ─────────────────────────────────────

  static ECSignature? _decodeDerEcdsaSignature(Uint8List bytes) {
    try {
      int offset = 0;
      if (bytes[offset++] != 0x30) return null; // SEQUENCE
      offset = _skipLength(bytes, offset);

      if (bytes[offset++] != 0x02) return null; // INTEGER r
      final rLen = _parseLength(bytes, offset);
      offset = _skipLength(bytes, offset);
      final rBytes = bytes.sublist(offset, offset + rLen);
      offset += rLen;
      final r = _bytesToBigInt(rBytes);

      if (bytes[offset++] != 0x02) return null; // INTEGER s
      final sLen = _parseLength(bytes, offset);
      offset = _skipLength(bytes, offset);
      final sBytes = bytes.sublist(offset, offset + sLen);
      final s = _bytesToBigInt(sBytes);

      return ECSignature(r, s);
    } catch (_) {
      return null;
    }
  }

  static int _parseLength(Uint8List bytes, int offset) {
    final first = bytes[offset];
    if ((first & 0x80) == 0) return first;
    final numOctets = first & 0x7F;
    int len = 0;
    for (int i = 0; i < numOctets; i++) {
      len = (len << 8) | bytes[offset + 1 + i];
    }
    return len;
  }

  static int _skipLength(Uint8List bytes, int offset) {
    final first = bytes[offset];
    if ((first & 0x80) == 0) return offset + 1;
    final numOctets = first & 0x7F;
    return offset + 1 + numOctets;
  }

  static Uint8List _encodeDerLength(int length) {
    if (length < 128) {
      return Uint8List.fromList([length]);
    }
    final bytes = <int>[];
    var temp = length;
    while (temp > 0) {
      bytes.insert(0, temp & 0xFF);
      temp >>= 8;
    }
    return Uint8List.fromList([0x80 | bytes.length, ...bytes]);
  }

  static Uint8List _encodeDerInteger(BigInt value) {
    var bytes = _bigIntToBytes(value);
    if (bytes.isNotEmpty && (bytes[0] & 0x80) != 0) {
      bytes = Uint8List.fromList([0x00, ...bytes]);
    }
    final len = _encodeDerLength(bytes.length);
    return Uint8List.fromList([0x02, ...len, ...bytes]);
  }

  static Uint8List _encodeDerSequence(List<Uint8List> elements) {
    final content = elements.expand((e) => e).toList();
    final len = _encodeDerLength(content.length);
    return Uint8List.fromList([0x30, ...len, ...content]);
  }

  static Uint8List _bigIntToBytes(BigInt number) {
    int bytesNeeded = (number.bitLength + 7) >> 3;
    if (bytesNeeded == 0) bytesNeeded = 1;
    final result = Uint8List(bytesNeeded);
    var temp = number;
    for (int i = bytesNeeded - 1; i >= 0; i--) {
      result[i] = (temp & BigInt.from(0xFF)).toInt();
      temp = temp >> 8;
    }
    return result;
  }

  static Uint8List _bigIntToFixedBytes(BigInt number, int byteLength) {
    final raw = _bigIntToBytes(number);
    if (raw.length == byteLength) return raw;
    final fixed = Uint8List(byteLength);
    if (raw.length > byteLength) {
      fixed.setRange(0, byteLength, raw.sublist(raw.length - byteLength));
    } else {
      fixed.setRange(byteLength - raw.length, byteLength, raw);
    }
    return fixed;
  }

  static BigInt _bytesToBigInt(Uint8List bytes) {
    BigInt result = BigInt.zero;
    for (int byte in bytes) {
      result = (result << 8) | BigInt.from(byte);
    }
    return result;
  }
}
