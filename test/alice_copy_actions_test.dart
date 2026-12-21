import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_alice/model/alice_http_call.dart';
import 'package:flutter_alice/model/alice_http_request.dart';
import 'package:flutter_alice/model/alice_http_response.dart';
import 'package:flutter_alice/ui/widget/alice_base_mixin.dart';
import 'package:flutter_alice/ui/widget/alice_call_overview_widget.dart';
import 'package:flutter_alice/ui/widget/alice_call_request_widget.dart';
import 'package:flutter_alice/ui/widget/alice_call_response_widget.dart';
import 'package:flutter_test/flutter_test.dart';

class _Helpers with AliceBaseMixin {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String? clipboardText;

  setUp(() {
    clipboardText = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboardText = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<void> pump(WidgetTester tester, Widget child) {
    return tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  }

  /// Taps the Copy action on the same line as [label].
  Future<void> tapCopyNextTo(WidgetTester tester, String label) async {
    final row = find.ancestor(
      of: find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().startsWith(label),
      ),
      matching: find.byType(Row),
    );
    await tester.tap(
      find.descendant(of: row.first, matching: find.text('Copy')),
    );
    await tester.pump();
  }

  AliceHttpCall buildCall() {
    return AliceHttpCall(1)
      ..method = 'POST'
      ..server = 'api.example.com'
      ..endpoint = '/users'
      ..uri = 'https://api.example.com/users?page=2'
      ..secure = true
      ..loading = false
      ..request = (AliceHttpRequest()
        ..headers = {'content-type': 'application/json', 'X-Id': '7'}
        ..body = '{"name":"Ali"}')
      ..response = (AliceHttpResponse()
        ..status = 200
        ..headers = {'content-type': 'application/json'}
        ..body = {'id': 1, 'tags': <String>[]});
  }

  group('formatBodyForCopy', () {
    final helpers = _Helpers();

    test('pretty-prints a JSON string', () {
      expect(
        helpers.formatBodyForCopy('{"a":1}'),
        '{\n  "a": 1\n}',
      );
    });

    test('pretty-prints a Map or List', () {
      expect(helpers.formatBodyForCopy({'a': 1}), '{\n  "a": 1\n}');
      expect(helpers.formatBodyForCopy([1]), '[\n  1\n]');
    });

    test('returns text that is not JSON as is', () {
      expect(helpers.formatBodyForCopy('hello'), 'hello');
      expect(helpers.formatBodyForCopy('42'), '42');
    });
  });

  test('formatHeadersForCopy writes one `Key: value` per line', () {
    expect(
      _Helpers().formatHeadersForCopy({'Accept': '*/*', 'X-Id': 7}),
      'Accept: */*\nX-Id: 7',
    );
  });

  testWidgets('overview shows the full URL and copies it', (tester) async {
    await pump(tester, AliceCallOverviewWidget(buildCall()));

    expect(
      find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText() ==
                'URL: \t\t\thttps://api.example.com/users?page=2',
      ),
      findsOneWidget,
    );

    await tapCopyNextTo(tester, 'URL:');
    expect(clipboardText, 'https://api.example.com/users?page=2');
    expect(find.text('URL copied to clipboard'), findsOneWidget);
  });

  testWidgets('request tab copies the body and headers', (tester) async {
    await pump(tester, AliceCallRequestWidget(buildCall().request!));

    await tapCopyNextTo(tester, 'Body:');
    expect(clipboardText, '{\n  "name": "Ali"\n}');
    expect(find.text('Body copied to clipboard'), findsOneWidget);

    await tapCopyNextTo(tester, 'Headers:');
    expect(clipboardText, 'content-type: application/json\nX-Id: 7');
  });

  testWidgets('request tab has no body Copy action for an empty body',
      (tester) async {
    await pump(
      tester,
      AliceCallRequestWidget(AliceHttpRequest()..headers = {}),
    );
    expect(find.text('Copy'), findsNothing);
  });

  testWidgets('response tab copies the body and headers', (tester) async {
    await pump(tester, AliceCallResponseWidget(buildCall()));

    await tapCopyNextTo(tester, 'Body:');
    expect(clipboardText, '{\n  "id": 1,\n  "tags": []\n}');

    await tapCopyNextTo(tester, 'Headers:');
    expect(clipboardText, 'content-type: application/json');
  });
}
