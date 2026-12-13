import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kala/core/utils/moodle_auth_parser.dart';

String _md5Hex(String value) => md5.convert(utf8.encode(value)).toString();

void main() {
  group('MoodleAuthParser.generatePassport', () {
    test('generates 32 lowercase hex characters', () {
      final passportA = MoodleAuthParser.generatePassport();
      final passportB = MoodleAuthParser.generatePassport();

      expect(passportA, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(passportB, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(passportA, isNot(equals(passportB)));
    });
  });

  group('MoodleAuthParser.buildLaunchUrl', () {
    test('builds CeLOE SSO launch URL with default site and scheme', () {
      const passport = '0123456789abcdef0123456789abcdef';
      final url = MoodleAuthParser.buildLaunchUrl(passport: passport);
      final parsed = Uri.parse(url);

      expect(parsed.scheme, 'https');
      expect(parsed.host, 'lms.telkomuniversity.ac.id');
      expect(parsed.path, '/admin/tool/mobile/launch.php');
      expect(parsed.queryParameters, {
        'service': 'moodle_mobile_app',
        'passport': passport,
        'urlscheme': 'moodlemobile',
      });
    });

    test('normalizes trailing slash on custom siteUrl', () {
      final url = MoodleAuthParser.buildLaunchUrl(
        siteUrl: 'https://moodle.example.edu/lms///',
        passport: 'abc123',
        urlScheme: 'kalaapp',
      );
      final parsed = Uri.parse(url);

      expect(parsed.path, '/lms/admin/tool/mobile/launch.php');
      expect(parsed.queryParameters['urlscheme'], 'kalaapp');
    });
  });

  group('MoodleAuthParser.parseLaunchCallbackUrl', () {
    const siteUrl = MoodleAuthParser.defaultCeloeBaseUrl;
    const passport = 'deadbeefcafebabe0123456789abcdef';

    test('parses valid 3-part base64 callback payload', () {
      final signature = _md5Hex('$siteUrl$passport');
      final encoded = base64.encode(
        utf8.encode('$signature:::ws_token_123:::private_token_456'),
      );

      final bundle = MoodleAuthParser.parseLaunchCallbackUrl(
        'moodlemobile://token=$encoded',
        siteUrl: siteUrl,
        passport: passport,
      );

      expect(bundle.wsToken, 'ws_token_123');
      expect(bundle.privateToken, 'private_token_456');
      expect(bundle.signature, signature);
      expect(bundle.toString(), isNot(contains('ws_token_123')));
      expect(bundle.toString(), isNot(contains('private_token_456')));
    });

    test('parses valid 2-part base64 callback payload', () {
      final signature = _md5Hex('$siteUrl$passport');
      final encoded = base64.encode(utf8.encode('$signature:::ws_token_only'));

      final bundle = MoodleAuthParser.parseLaunchCallbackUrl(
        'moodlemobile://token=$encoded',
        siteUrl: siteUrl,
        passport: passport,
      );

      expect(bundle.wsToken, 'ws_token_only');
      expect(bundle.privateToken, isNull);
    });

    test('handles case-insensitive scheme, URL encoding, and missing padding', () {
      final signature = _md5Hex('$siteUrl/$passport');
      final rawBase64 = base64
          .encode(utf8.encode('$signature:::tok+/=1:::priv2'))
          .replaceAll('=', '');
      final urlEncoded = Uri.encodeComponent(rawBase64);

      final bundle = MoodleAuthParser.parseLaunchCallbackUrl(
        'MoodleMobile://token=$urlEncoded#done',
        siteUrl: '$siteUrl/',
        passport: passport,
      );

      expect(bundle.wsToken, 'tok+/=1');
      expect(bundle.privateToken, 'priv2');
    });

    test('treats empty 3rd private token segment as null', () {
      final signature = _md5Hex('$siteUrl$passport');
      final encoded = base64.encode(utf8.encode('$signature:::ws_only:::'));

      final bundle = MoodleAuthParser.parseLaunchCallbackUrl(
        'moodlemobile://token=$encoded',
        siteUrl: siteUrl,
        passport: passport,
      );

      expect(bundle.wsToken, 'ws_only');
      expect(bundle.privateToken, isNull);
    });

    test('rejects callback with invalid signature', () {
      final wrongSignature = _md5Hex('${siteUrl}wrong_passport');
      final encoded = base64.encode(
        utf8.encode('$wrongSignature:::ws_token_123:::private_token_456'),
      );

      expect(
        () => MoodleAuthParser.parseLaunchCallbackUrl(
          'moodlemobile://token=$encoded',
          siteUrl: siteUrl,
          passport: passport,
        ),
        throwsFormatException,
      );
    });

    test('rejects malformed URLs, bad base64, and wrong part counts', () {
      expect(
        () => MoodleAuthParser.parseLaunchCallbackUrl(
          'https://lms.telkomuniversity.ac.id/token=abc',
          siteUrl: siteUrl,
          passport: passport,
        ),
        throwsFormatException,
      );

      expect(
        () => MoodleAuthParser.parseLaunchCallbackUrl(
          'moodlemobile://token=%%%invalid%%%',
          siteUrl: siteUrl,
          passport: passport,
        ),
        throwsFormatException,
      );

      final singlePart = base64.encode(utf8.encode('only_one_part'));
      expect(
        () => MoodleAuthParser.parseLaunchCallbackUrl(
          'moodlemobile://token=$singlePart',
          siteUrl: siteUrl,
          passport: passport,
        ),
        throwsFormatException,
      );

      final fourParts = base64.encode(utf8.encode('a:::b:::c:::d'));
      expect(
        () => MoodleAuthParser.parseLaunchCallbackUrl(
          'moodlemobile://token=$fourParts',
          siteUrl: siteUrl,
          passport: passport,
        ),
        throwsFormatException,
      );
    });
  });

  group('MoodleAuthParser.parseQrLoginUrl', () {
    test('parses qrlogin key and userid from Moodle type-2 QR URL', () {
      final payload = MoodleAuthParser.parseQrLoginUrl(
        'MoodleMobile://https://lms.telkomuniversity.ac.id/?qrlogin=secret_qr_key&userid=42190',
      );

      expect(payload.isQrKeyLogin, isTrue);
      expect(payload.hasDirectToken, isFalse);
      expect(payload.siteUrl, 'https://lms.telkomuniversity.ac.id');
      expect(payload.qrLoginKey, 'secret_qr_key');
      expect(payload.userId, 42190);
    });

    test('parses moodlemobile://token=<base64> QR payload', () {
      final encoded = base64.encode(
        utf8.encode('sig_abc:::qr_ws_token:::qr_private_token'),
      );

      final payload = MoodleAuthParser.parseQrLoginUrl(
        'moodlemobile://token=$encoded',
      );

      expect(payload.hasDirectToken, isTrue);
      expect(payload.isQrKeyLogin, isFalse);
      expect(payload.wsToken, 'qr_ws_token');
      expect(payload.privateToken, 'qr_private_token');
      expect(payload.signature, 'sig_abc');
    });

    test('parses moodlemobile://https://...?token=...&privatetoken=... payload', () {
      final payload = MoodleAuthParser.parseQrLoginUrl(
        'moodlemobile://https://lms.telkomuniversity.ac.id?token=direct_tok&privatetoken=direct_priv',
      );

      expect(payload.hasDirectToken, isTrue);
      expect(payload.siteUrl, 'https://lms.telkomuniversity.ac.id');
      expect(payload.wsToken, 'direct_tok');
      expect(payload.privateToken, 'direct_priv');
    });

    test('rejects invalid QR login URLs', () {
      expect(
        () => MoodleAuthParser.parseQrLoginUrl(
          'https://lms.telkomuniversity.ac.id/?qrlogin=abc&userid=1',
        ),
        throwsFormatException,
      );

      expect(
        () => MoodleAuthParser.parseQrLoginUrl(
          'moodlemobile://https://lms.telkomuniversity.ac.id/?qrlogin=abc',
        ),
        throwsFormatException,
      );

      expect(
        () => MoodleAuthParser.parseQrLoginUrl(
          'moodlemobile://https://lms.telkomuniversity.ac.id/?qrlogin=abc&userid=notanint',
        ),
        throwsFormatException,
      );

      expect(
        () => MoodleAuthParser.parseQrLoginUrl(
          'moodlemobile://http://lms.telkomuniversity.ac.id/?qrlogin=abc&userid=1',
        ),
        throwsFormatException,
      );

      expect(
        () => MoodleAuthParser.parseQrLoginUrl(
          'moodlemobile://https://lms.telkomuniversity.ac.id/',
        ),
        throwsFormatException,
      );
    });
  });
}
