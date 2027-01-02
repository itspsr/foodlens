import 'dart:convert';
import 'package:http/http.dart' as http;

enum FeedbackReason { wrong, offensive }

Future<bool> sendFeedback(FeedbackReason reason, {http.Client? transport}) async {
  final client = transport ?? http.Client();
  try {
    final request = http.Request('POST', Uri.https(
      'foodlens-feedback-itspsr.resilientseed16.chatgpt.site', '/v1/flag'))
      ..followRedirects = false
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode({'reason': reason.name});
    final response = await client.send(request).timeout(const Duration(seconds: 12));
    if (response.statusCode < 200 || response.statusCode >= 300) return false;
    final body = await response.stream.expand((chunk)=>chunk).take(513).toList().timeout(const Duration(seconds: 5));
    return body.length<=512 && jsonDecode(utf8.decode(body))['accepted'] == true;
  } catch (_) {
    return false;
  } finally {
    if (transport == null) client.close();
  }
}
