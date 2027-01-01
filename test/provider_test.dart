import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:foodlens/provider.dart';

void main() {
  test('reject insecure, ambiguous or credential-bearing URLs', () {
    for (final url in [
      'http://host',
      'https://me@host',
      'https://host?key=yes',
      'https://host/#x',
    ]) {
      expect(
        () => ProviderConfig(Uri.parse(url), 'model', ''),
        throwsA(isA<String>()),
      );
    }
  });
  test(
    'key goes only to configured host, no redirects or body credentials',
    () async {
      final p = ProviderConfig(
        Uri.parse('https://provider.invalid/v1/'),
        'vision',
        'session-only',
      );
      final r = await p.request(
        Uint8List(4),
        transport: MockClient((req) async {
          expect(
            req.url.toString(),
            'https://provider.invalid/v1/chat/completions',
          );
          expect(req.headers['authorization'], 'Bearer session-only');
          expect(req.followRedirects, false);
          expect(req.body.contains('session-only'), false);
          return Response(
            jsonEncode({
              'choices': [
                {
                  'message': {'content': '{"status":"non_food","items":[]}'},
                },
              ],
            }),
            200,
          );
        }),
      );
      expect(r['status'], 'non_food');
    },
  );
  test('reject malformed estimates', () {
    for (final m in [
      {'status': 'food', 'items': []},
      {
        'status': 'food',
        'items': [
          {'grams': -1},
        ],
      },
      {'status': 'other', 'items': []},
    ]) {
      expect(() => validateScan(m), throwsA(isA<String>()));
    }
  });
}
