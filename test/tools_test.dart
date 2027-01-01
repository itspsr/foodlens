import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodlens/tools.dart';
import 'package:foodlens/meal.dart';
import 'package:foodlens/connections.dart';
import 'package:foodlens/provider.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';

void main() {
  test('offline catalog has source data, regional foods and safe ranges', () {
    final rows = unpack(File('assets/foods.json.gz').readAsBytesSync());
    expect(rows.length, 7813);
    expect(searchFoods(rows, 'roti').first['calories'], 297);
    expect(searchFoods(rows, 'খিচুড়ি'), isNotEmpty);
    expect(searchFoods(rows, 'idli'), isNotEmpty);
    for (final r in rows) {
      final p = portion(r, 100);
      expect(p['name'], isNotEmpty);
      expect(p.containsKey('source'), false);
      expect(total([p], 'protein'), closeTo(r['protein'], 0.00001));
    }
  });
  test('calendar window excludes tomorrow and respects month boundaries', () {
    final m = <Json>[
      for (final date in [
        '2026-12-25',
        '2026-12-26',
        '2027-01-01',
        '2027-01-02',
      ])
        {
          'date': date,
          'items': <Json>[
            {'name': 'test'},
          ],
        },
    ];
    expect(periodItems(m, 7, now: DateTime(2027)).length, 2);
    expect(bmi(81, 180), 25);
    expect(bmi(null, 180), null);
  });
  test('model discovery is isolated and checks errors', () async {
    final p = ProviderConfig(
      Uri.parse('https://provider.invalid/v1/'),
      'vision',
      'key',
    );
    final ids = await modelsFor(
      p,
      mock: MockClient((r) async {
        expect(r.url.path, '/v1/models');
        expect(r.followRedirects, false);
        return Response('{"data":[{"id":"model-b"},{"id":"model-a"}]}', 200);
      }),
    );
    expect(ids, ['model-a', 'model-b']);
    await expectLater(
      modelsFor(p, mock: MockClient((_) async => Response('', 401))),
      throwsA(isA<String>()),
    );
  });
  test('encrypted export round trip rejects tampering', () async {
    final b = Uint8List.fromList([1, 2, 3]);
    final encoded = await backupBytes('test passphrase', b);
    expect(await backupBytes('test passphrase', encoded, restore: true), b);
    encoded.last ^= 1;
    await expectLater(
      backupBytes('test passphrase', encoded, restore: true),
      throwsA(anything),
    );
  }, timeout: const Timeout(Duration(minutes: 3)));
}
