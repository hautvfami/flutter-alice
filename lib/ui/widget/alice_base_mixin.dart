import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_alice/helper/alice_convert_helper.dart';
import 'package:flutter_alice/theme/alice_widgets.dart';
import 'package:flutter_alice/ui/utils/alice_parser.dart';

mixin AliceBaseMixin {
  Widget getListRow(String name, String value) {
    return AliceListRow(name: name, value: value);
  }

  /// A [getListRow] with a Copy action on its right.
  Widget getCopyableListRow(String name, String value, VoidCallback onCopy) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: getListRow(name, value)),
        AliceCopyButton(onTap: onCopy),
      ],
    );
  }

  void copyToClipboard(
    BuildContext context,
    String text, {
    required String label,
  }) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Headers as `Key: value` lines.
  String formatHeadersForCopy(Map<String, dynamic> headers) =>
      headers.entries.map((e) => '${e.key}: ${e.value}').join('\n');

  /// Pretty-printed JSON when [body] is JSON, otherwise the raw text.
  String formatBodyForCopy(dynamic body) {
    dynamic json = body;
    if (body is String) {
      try {
        json = jsonDecode(body);
      } on FormatException {
        return body;
      }
    }
    if (json is Map || json is List) {
      return AliceParser.encoder.convert(json);
    }
    return body.toString();
  }

  String formatBytes(int bytes) => AliceConvertHelper.formatBytes(bytes);

  String formatDuration(int duration) =>
      AliceConvertHelper.formatTime(duration);

  String? formatBody(dynamic body, String? contentType) =>
      AliceParser.formatBody(body, contentType);

  String? getContentType(Map<String, dynamic>? headers) =>
      AliceParser.getContentType(headers);

  List<Widget> buildMapRows(
    String title,
    Map<String, dynamic>? map, {
    String? emptyText,
    VoidCallback? onCopy,
  }) {
    final rows = <Widget>[];
    final isEmpty = map == null || map.isEmpty;
    if (isEmpty || onCopy == null) {
      rows.add(getListRow(
        "$title: ",
        isEmpty ? (emptyText ?? "$title are empty") : "",
      ));
    } else {
      rows.add(getCopyableListRow("$title: ", "", onCopy));
    }
    if (!isEmpty) {
      map.forEach((key, value) {
        rows.add(getListRow("   • $key:", value.toString()));
      });
    }
    return rows;
  }
}
