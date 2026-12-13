import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Token pair extracted from a Moodle Mobile SSO launch callback.
class MoodleTokenBundle {
  /// Creates a token bundle from a parsed Moodle callback.
  const MoodleTokenBundle({
    required this.wsToken,
    this.privateToken,
    this.signature,
  });

  /// Moodle Web Services token (`wstoken`).
  final String wsToken;

  /// Optional Moodle private token (`privatetoken`) for auto-login sessions.
  final String? privateToken;

  /// MD5 verification signature returned in the callback payload.
  final String? signature;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MoodleTokenBundle &&
        other.wsToken == wsToken &&
        other.privateToken == privateToken &&
        other.signature == signature;
  }

  @override
  int get hashCode => Object.hash(wsToken, privateToken, signature);

  @override
  String toString() =>
      'MoodleTokenBundle(wsToken: <redacted>, '
      'hasPrivateToken: ${privateToken != null})';
}

/// Parsed payload from a Moodle Mobile QR login or deep-link URL.
class QrLoginPayload {
  /// Creates a parsed QR login payload.
  const QrLoginPayload({
    this.siteUrl,
    this.qrLoginKey,
    this.userId,
    this.wsToken,
    this.privateToken,
    this.signature,
  });

  /// Normalized Moodle base URL if embedded in the QR link.
  final String? siteUrl;

  /// One-time QR login key for `tool_mobile_get_tokens_for_qr_login`.
  final String? qrLoginKey;

  /// Moodle user ID paired with [qrLoginKey].
  final int? userId;

  /// Direct Web Services token when the QR code contains a token directly.
  final String? wsToken;

  /// Optional private token when provided directly in the QR payload.
  final String? privateToken;

  /// Optional callback signature when decoded from a `token=` payload.
  final String? signature;

  /// Whether this payload uses `tool_mobile_get_tokens_for_qr_login`.
  bool get isQrKeyLogin => qrLoginKey != null && qrLoginKey!.isNotEmpty;

  /// Whether this payload already carries a direct [wsToken].
  bool get hasDirectToken => wsToken != null && wsToken!.isNotEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is QrLoginPayload &&
        other.siteUrl == siteUrl &&
        other.qrLoginKey == qrLoginKey &&
        other.userId == userId &&
        other.wsToken == wsToken &&
        other.privateToken == privateToken &&
        other.signature == signature;
  }

  @override
  int get hashCode => Object.hash(
        siteUrl,
        qrLoginKey,
        userId,
        wsToken,
        privateToken,
        signature,
      );

  @override
  String toString() =>
      'QrLoginPayload(siteUrl: $siteUrl, hasQrKey: $isQrKeyLogin, '
      'userId: $userId, hasDirectToken: $hasDirectToken)';
}

/// Builds Moodle Mobile SSO launch URLs and parses callback/QR login URLs.
abstract final class MoodleAuthParser {
  /// Default CeLOE Telkom University LMS base URL.
  static const String defaultCeloeBaseUrl = 'https://lms.telkomuniversity.ac.id';

  static const String _defaultService = 'moodle_mobile_app';
  static const String _defaultScheme = 'moodlemobile';
  static const String _launchPath = '/admin/tool/mobile/launch.php';

  /// Generates a cryptographically secure 32-character lowercase hex passport.
  static String generatePassport([Random? random]) {
    final rng = random ?? Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Builds the Moodle Mobile SSO `launch.php` URL for embedded WebView login.
  static String buildLaunchUrl({
    String siteUrl = defaultCeloeBaseUrl,
    required String passport,
    String urlScheme = _defaultScheme,
  }) {
    if (passport.trim().isEmpty) {
      throw const FormatException('Passport must not be empty.');
    }
    if (urlScheme.trim().isEmpty) {
      throw const FormatException('URL scheme must not be empty.');
    }

    final normalizedBase = _normalizeSiteUrl(siteUrl);
    final baseUri = Uri.parse(normalizedBase);
    final basePath = baseUri.path.replaceAll(RegExp(r'/+$'), '');

    return baseUri.replace(
      path: '$basePath$_launchPath',
      queryParameters: <String, String>{
        'service': _defaultService,
        'passport': passport,
        'urlscheme': urlScheme,
      },
    ).toString();
  }

  /// Parses and verifies a `moodlemobile://token=<base64>` SSO callback URL.
  ///
  /// Throws a [FormatException] if the scheme, payload encoding, structure, or
  /// MD5 signature (`md5(siteUrl + passport)`) is invalid.
  static MoodleTokenBundle parseLaunchCallbackUrl(
    String url, {
    required String siteUrl,
    required String passport,
  }) {
    if (passport.isEmpty) {
      throw const FormatException('Passport must not be empty.');
    }

    final normalizedBase = _normalizeSiteUrl(siteUrl);
    final rest = _stripMoodleMobileScheme(url);
    final encodedToken = _extractTokenAssignment(rest);
    final decoded = _decodeTokenPayload(encodedToken);

    final expectedNoSlash = _md5Hex('$normalizedBase$passport');
    final expectedWithSlash = _md5Hex('$normalizedBase/$passport');
    final normalizedSignature = decoded.signature.toLowerCase();

    if (normalizedSignature != expectedNoSlash &&
        normalizedSignature != expectedWithSlash) {
      throw const FormatException('Invalid Moodle SSO callback signature.');
    }

    return MoodleTokenBundle(
      wsToken: decoded.wsToken,
      privateToken: decoded.privateToken,
      signature: decoded.signature,
    );
  }

  /// Parses a Moodle Mobile QR login URL into a [QrLoginPayload].
  ///
  /// Supports:
  /// - `moodlemobile://https://.../?qrlogin=<key>&userid=<id>`
  /// - `moodlemobile://token=<base64>`
  /// - `moodlemobile://https://...?token=<token>&privatetoken=<privatetoken>`
  static QrLoginPayload parseQrLoginUrl(String raw) {
    final rest = _stripMoodleMobileScheme(raw);

    if (rest.toLowerCase().startsWith('token=')) {
      final encodedToken = _extractTokenAssignment(rest);
      final decoded = _decodeTokenPayload(encodedToken);
      return QrLoginPayload(
        wsToken: decoded.wsToken,
        privateToken: decoded.privateToken,
        signature: decoded.signature,
      );
    }

    final lowerRest = rest.toLowerCase();
    if (!lowerRest.startsWith('https://') && !lowerRest.startsWith('http://')) {
      throw const FormatException('Unsupported Moodle QR login URL format.');
    }

    final innerUri = Uri.tryParse(rest);
    if (innerUri == null || innerUri.host.isEmpty) {
      throw const FormatException('Invalid site URL inside Moodle QR payload.');
    }

    final siteUrl = _normalizeParsedUriOriginAndPath(innerUri);
    final params = innerUri.queryParameters;

    final qrLoginKey = params['qrlogin'];
    if (qrLoginKey != null) {
      if (qrLoginKey.isEmpty) {
        throw const FormatException('QR login key must not be empty.');
      }
      final userIdRaw = params['userid'];
      if (userIdRaw == null || userIdRaw.isEmpty) {
        throw const FormatException('QR login URL is missing userid.');
      }
      final userId = int.tryParse(userIdRaw);
      if (userId == null) {
        throw const FormatException('QR login userid must be a valid integer.');
      }
      return QrLoginPayload(
        siteUrl: siteUrl,
        qrLoginKey: qrLoginKey,
        userId: userId,
      );
    }

    final wsToken = params['token'];
    if (wsToken != null) {
      if (wsToken.isEmpty) {
        throw const FormatException('Token parameter must not be empty.');
      }
      final privateTokenRaw = params['privatetoken'];
      return QrLoginPayload(
        siteUrl: siteUrl,
        wsToken: wsToken,
        privateToken:
            (privateTokenRaw != null && privateTokenRaw.isNotEmpty)
                ? privateTokenRaw
                : null,
      );
    }

    throw const FormatException(
      'Moodle QR login URL does not contain qrlogin or token parameters.',
    );
  }

  static String _stripMoodleMobileScheme(String rawUrl) {
    final trimmed = rawUrl.trim();
    const expectedPrefix = '$_defaultScheme://';
    if (trimmed.length <= expectedPrefix.length ||
        trimmed.substring(0, expectedPrefix.length).toLowerCase() !=
            expectedPrefix) {
      throw const FormatException(
        'URL must use the moodlemobile:// scheme.',
      );
    }
    return trimmed.substring(expectedPrefix.length);
  }

  static String _extractTokenAssignment(String rest) {
    if (!rest.toLowerCase().startsWith('token=')) {
      throw const FormatException('Expected moodlemobile://token= payload.');
    }
    // Strip any URL fragment if a browser appended `#...` during redirect.
    final withoutFragment = rest.substring('token='.length).split('#').first;
    if (withoutFragment.isEmpty) {
      throw const FormatException('Moodle token payload is empty.');
    }
    return withoutFragment;
  }

  static ({String signature, String wsToken, String? privateToken})
      _decodeTokenPayload(String rawEncoded) {
    final String urlDecoded;
    try {
      urlDecoded = Uri.decodeComponent(rawEncoded).trim();
    } on ArgumentError catch (e) {
      throw FormatException('Invalid URL encoding in token payload: $e');
    }

    if (urlDecoded.isEmpty) {
      throw const FormatException('Moodle token payload is empty.');
    }

    // Support standard base64 and URL-safe base64 with optional missing padding.
    final standardBase64 = urlDecoded.replaceAll('-', '+').replaceAll('_', '/');

    final String decodedText;
    try {
      final normalized = base64.normalize(standardBase64);
      decodedText = utf8.decode(base64.decode(normalized));
    } on FormatException catch (e) {
      throw FormatException('Invalid Base64 token payload: ${e.message}');
    }

    final parts = decodedText.split(':::');
    if (parts.length < 2 || parts.length > 3) {
      throw const FormatException(
        'Decoded Moodle token payload must have 2 or 3 parts.',
      );
    }

    final signature = parts[0];
    final wsToken = parts[1];
    final privateToken =
        parts.length == 3 && parts[2].isNotEmpty ? parts[2] : null;

    if (signature.isEmpty || wsToken.isEmpty) {
      throw const FormatException(
        'Moodle token payload must include non-empty signature and token.',
      );
    }

    return (
      signature: signature,
      wsToken: wsToken,
      privateToken: privateToken,
    );
  }

  static String _normalizeSiteUrl(String siteUrl) {
    final trimmed = siteUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null ||
        (parsed.scheme.toLowerCase() != 'http' &&
            parsed.scheme.toLowerCase() != 'https') ||
        parsed.host.isEmpty) {
      throw const FormatException('Invalid Moodle site URL.');
    }
    return _normalizeParsedUriOriginAndPath(parsed);
  }

  static String _normalizeParsedUriOriginAndPath(Uri uri) {
    final cleanPath = uri.path.replaceAll(RegExp(r'/+$'), '');
    final portSegment = uri.hasPort ? ':${uri.port}' : '';
    return '${uri.scheme.toLowerCase()}://${uri.host}$portSegment$cleanPath';
  }

  static String _md5Hex(String input) {
    return md5.convert(utf8.encode(input)).toString();
  }
}
