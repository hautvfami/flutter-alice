import 'dart:convert';

import 'package:flutter_alice/model/alice_http_error.dart';
import 'package:flutter_alice/model/alice_http_request.dart';
import 'package:flutter_alice/model/alice_http_response.dart';

class AliceHttpCall {
  final int id;
  String client = "";
  bool loading = true;
  bool secure = false;
  String method = "";
  String endpoint = "";
  String server = "";
  String uri = "";
  int duration = 0;

  AliceHttpRequest? request;
  AliceHttpResponse? response;
  AliceHttpError? error;

  AliceHttpCall(this.id);

  void setResponse(AliceHttpResponse response) {
    this.response = response;
    loading = false;
  }

  String getCurlCommand() {
    var compressed = false;
    final buffer = StringBuffer("curl -X $method");
    final headers = Map<String, dynamic>.from(request?.headers ?? {});
    headers.removeWhere((key, _) => key.toLowerCase() == 'content-length');
    headers.forEach((key, value) {
      if (key.toLowerCase() == 'accept-encoding' &&
          value.toString().toLowerCase().contains('gzip')) {
        compressed = true;
      }
      buffer.write(" -H ${_shellQuote('$key: $value')}");
    });

    final formDataFields = request?.formDataFields ?? const [];
    final formDataFiles = request?.formDataFiles ?? const [];
    final isFormData = formDataFields.isNotEmpty || formDataFiles.isNotEmpty;

    final body = request?.body;
    if (!isFormData && body != null && body != '') {
      final requestBody =
          body is Map || body is List ? jsonEncode(body) : body.toString();
      buffer.write(" --data ${_shellQuote(requestBody)}");
    }

    for (final field in formDataFields) {
      buffer.write(
          " --form-string ${_shellQuote('${field.name}=${field.value}')}");
    }

    for (final file in formDataFiles) {
      final name = file.name.isNotEmpty ? file.name : file.fileName;
      buffer.write(" --form ${_shellQuote('$name=@${file.fileName}')}");
    }

    if (compressed) {
      buffer.write(" --compressed");
    }

    final targetUrl = uri.isNotEmpty
        ? uri
        : '${secure ? "https://" : "http://"}$server$endpoint';
    buffer.write(" ${_shellQuote(targetUrl)}");

    return buffer.toString();
  }

  /// Quotes [value] as one shell word. Values with line breaks use ANSI-C
  /// quoting (`$'...'`) so the command stays on a single line.
  static String _shellQuote(String value) {
    if (!value.contains('\n') && !value.contains('\r')) {
      return "'${value.replaceAll("'", r"'\''")}'";
    }
    final escaped = value
        .replaceAll(r'\', r'\\')
        .replaceAll("'", r"\'")
        .replaceAll('\n', r'\n')
        .replaceAll('\r', r'\r');
    return "\$'$escaped'";
  }
}
