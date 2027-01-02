import 'package:flutter_test/flutter_test.dart';
import 'package:foodlens/feedback.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';

void main() {
  for (final reason in FeedbackReason.values) {
    test('only sends the category ${reason.name}', () async {
      late Request sent;
      final client = MockClient((req) async {
        sent = req;
        return Response('{"accepted":true}', 201);
      });
      expect(await sendFeedback(reason, transport:client), isTrue);
      expect(sent.body, '{"reason":"${reason.name}"}');
      expect(sent.headers.containsKey('authorization'),isFalse);
      expect(sent.url.scheme, 'https');
      expect(sent.url.path, '/v1/flag');
    });
  }
  test('does not acknowledge failed or incomplete submissions', () async {
    for (final response in [Response('{"accepted":true}',429),Response('{}',200),Response('bad',200),Response(' '*513,200)]) {
      expect(await sendFeedback(FeedbackReason.wrong,transport:MockClient((_) async=>response)),isFalse);
    }
  });
}
