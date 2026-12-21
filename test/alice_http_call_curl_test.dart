import 'package:flutter_alice/model/alice_form_data_field.dart';
import 'package:flutter_alice/model/alice_form_data_file.dart';
import 'package:flutter_alice/model/alice_http_call.dart';
import 'package:flutter_alice/model/alice_http_request.dart';
import 'package:flutter_test/flutter_test.dart';

AliceHttpCall _call({
  String method = 'POST',
  Map<String, dynamic> headers = const {},
  dynamic body = '',
  List<AliceFormDataField>? formDataFields,
  List<AliceFormDataFile>? formDataFiles,
  String uri = 'https://api.example.com/users',
}) {
  final request = AliceHttpRequest()
    ..headers = headers
    ..body = body
    ..formDataFields = formDataFields
    ..formDataFiles = formDataFiles;
  return AliceHttpCall(1)
    ..method = method
    ..uri = uri
    ..request = request;
}

void main() {
  group('AliceHttpCall.getCurlCommand', () {
    test('builds a GET command without a body', () {
      expect(
        _call(method: 'GET').getCurlCommand(),
        "curl -X GET 'https://api.example.com/users'",
      );
    });

    test('falls back to secure, server and endpoint when uri is empty', () {
      final call = _call(method: 'GET', uri: '')
        ..secure = true
        ..server = 'api.example.com'
        ..endpoint = '/users';
      expect(
        call.getCurlCommand(),
        "curl -X GET 'https://api.example.com/users'",
      );
    });

    test('JSON-encodes a Map body', () {
      expect(
        _call(body: {'name': 'Ali', 'age': 30}).getCurlCommand(),
        "curl -X POST --data '{\"name\":\"Ali\",\"age\":30}' "
        "'https://api.example.com/users'",
      );
    });

    test('JSON-encodes a List body', () {
      expect(
        _call(body: [1, 2]).getCurlCommand(),
        "curl -X POST --data '[1,2]' 'https://api.example.com/users'",
      );
    });

    test('uses a String body as is instead of encoding it again', () {
      expect(
        _call(body: '{"name":"Ali"}').getCurlCommand(),
        "curl -X POST --data '{\"name\":\"Ali\"}' "
        "'https://api.example.com/users'",
      );
    });

    test('escapes single quotes in the body and headers', () {
      final command = _call(
        headers: {'X-Note': "it's"},
        body: {'text': "don't"},
      ).getCurlCommand();
      expect(
        command,
        "curl -X POST -H 'X-Note: it'\\''s' "
        "--data '{\"text\":\"don'\\''t\"}' 'https://api.example.com/users'",
      );
    });

    test('keeps Arabic text unescaped', () {
      expect(
        _call(body: {'name': 'مرحبا'}).getCurlCommand(),
        "curl -X POST --data '{\"name\":\"مرحبا\"}' "
        "'https://api.example.com/users'",
      );
    });

    test('keeps JSON escape sequences intact in a Map body', () {
      // jsonEncode turns the newline into the two characters `\n`, which must
      // reach the server unchanged.
      expect(
        _call(body: {'text': 'a\nb'}).getCurlCommand(),
        "curl -X POST --data '{\"text\":\"a\\nb\"}' "
        "'https://api.example.com/users'",
      );
    });

    test('uses ANSI-C quoting for a body with line breaks', () {
      expect(
        _call(body: "line 1\nit's \\ line 2\r\n").getCurlCommand(),
        "curl -X POST --data \$'line 1\\nit\\'s \\\\ line 2\\r\\n' "
        "'https://api.example.com/users'",
      );
    });

    test('quotes the URL', () {
      expect(
        _call(method: 'GET', uri: "https://api.example.com/q?name=O'Neil&a=1")
            .getCurlCommand(),
        "curl -X GET 'https://api.example.com/q?name=O'\\''Neil&a=1'",
      );
    });

    test('drops the Content-Length header whatever its case', () {
      expect(
        _call(
          method: 'GET',
          headers: {'Content-Length': '10', 'content-length': '10'},
        ).getCurlCommand(),
        "curl -X GET 'https://api.example.com/users'",
      );
    });

    test('adds --compressed when Accept-Encoding includes gzip', () {
      for (final headers in [
        {'Accept-Encoding': 'gzip'},
        {'accept-encoding': 'gzip, deflate, br'},
      ]) {
        expect(
          _call(method: 'GET', headers: headers).getCurlCommand(),
          contains(' --compressed '),
        );
      }
      expect(
        _call(method: 'GET', headers: {'Accept-Encoding': 'br'})
            .getCurlCommand(),
        isNot(contains('--compressed')),
      );
    });

    test('writes form fields and files without a --data part', () {
      final command = _call(
        body: 'Form data',
        formDataFields: const [
          AliceFormDataField('name', "O'Neil"),
          AliceFormDataField('avatar', '@not-a-file'),
        ],
        formDataFiles: const [
          AliceFormDataFile('photo.png', 'image/png', 10, name: 'image'),
        ],
      ).getCurlCommand();
      expect(
        command,
        "curl -X POST --form-string 'name=O'\\''Neil' "
        "--form-string 'avatar=@not-a-file' "
        "--form 'image=@photo.png' 'https://api.example.com/users'",
      );
    });

    test('uses the file name as field name when the name is unknown', () {
      expect(
        _call(
          formDataFiles: const [
            AliceFormDataFile('photo.png', 'image/png', 10),
          ],
        ).getCurlCommand(),
        contains("--form 'photo.png=@photo.png'"),
      );
    });
  });
}
