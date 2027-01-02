import 'dart:convert';
import 'dart:io';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'meal.dart';

const device = MethodChannel('foodlens/device');
String dayKey(DateTime date) => date.toLocal().toString().substring(0, 10);
String get today => dayKey(DateTime.now());
double? bmi(num? kg, num? cm) => kg != null && cm != null && kg > 0 && cm > 0
    ? kg * 10000 / (cm * cm)
    : null;
List<Json> periodItems(List<Json> meals, int days, {DateTime? now}) {
  final date = now ?? DateTime.now();
  final start = dayKey(DateTime(date.year, date.month, date.day - days + 1));
  return meals
      .where((m) {
        final day = m['date'].toString().split(' ').first;
        return day.compareTo(start) >= 0 && day.compareTo(dayKey(date)) <= 0;
      })
      .expand<Json>((m) => List<Json>.from(m['items']))
      .toList();
}

List<Json> unpack(Uint8List bytes) {
  final raw = jsonDecode(utf8.decode(gzip.decode(bytes))) as List;
  return [
    for (final row in raw)
      <String, dynamic>{
        'name': row[0],
        'grams': 100,
        'calories': row[1],
        'protein': row[2],
        'carbs': row[3],
        'fat': row[4],
        'confidence': null,
        'source': row[5],
      },
  ];
}

Json portion(Json source, num grams) => {
  ...source,
  'name': source['name']
      .toString()
      .split(' · ')
      .first
      .replaceAll(RegExp(r'[^ -~]'), '')
      .trim()
      .substringSafe(),
  'grams': grams,
}..remove('source');

extension Short on String {
  String substringSafe() => length > 70 ? substring(0, 70) : this;
}

List<Json> searchFoods(List<Json> rows, String q) {
  final words = q
      .toLowerCase()
      .split(RegExp(r'[\s,]+'))
      .where((w) => w.isNotEmpty)
      .toList();
  return rows
      .where((e) {
        final name = e['name'].toString().toLowerCase();
        return words.every(name.contains);
      })
      .take(80)
      .toList();
}

Future<Uint8List> backupBytes(
  String password,
  Uint8List data, {
  bool restore = false,
}) async {
  final cipher = AesGcm.with256bits();
  final salt = restore
      ? data.sublist(0, 16)
      : Uint8List.fromList(
          await (await cipher.newSecretKey()).extractBytes(),
        ).sublist(0, 16);
  final key = await Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 600000,
    bits: 256,
  ).deriveKeyFromPassword(password: password, nonce: salt);
  if (restore) {
    final box = SecretBox.fromConcatenation(
      data.sublist(16),
      nonceLength: 12,
      macLength: 16,
    );
    return Uint8List.fromList(await cipher.decrypt(box, secretKey: key));
  }
  return Uint8List.fromList([
    ...salt,
    ...(await cipher.encrypt(data, secretKey: key)).concatenation(),
  ]);
}

Map<String, dynamic> parseBackup(String raw) {
  final d = jsonDecode(raw) as Json;
  if (d['profile'] is Json) {
    final l=d['profile']['language'] ?? 0;
    final theme=d['profile']['theme'] ?? 0;
    if(l is! int || l<0 || l>3 || theme is! int || theme<0 || theme>2) throw const FormatException();
  }
  if (d['version'] != 2 || d['profile'] is! Json || d['meals'] is! List)
    throw const FormatException();
  for (final m in d['meals']) {
    if (DateTime.tryParse(m['date']) == null ||
        m['report'] is! String ||
        m['items'] is! List ||
        m['items'].length > 20)
      throw const FormatException();
    for (final i in m['items']) {
      if (i['name'] is! String ||
          i['grams'] is! num ||
          i['grams'] <= 0 ||
          i['grams'] > 5000 ||
          fields.any(
            (k) =>
                i[k] is! num ||
                i[k] < 0 ||
                i[k] > (k == 'calories' ? 900 : 100),
          ))
        throw const FormatException();
    }
  }
  return d;
}
