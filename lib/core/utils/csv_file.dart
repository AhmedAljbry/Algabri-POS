import 'dart:convert';
import 'dart:typed_data';

class CsvFile {
  static Uint8List encode(
    Iterable<Iterable<Object?>> rows, {
    bool spreadsheetSafe = true,
  }) {
    String cell(Object? value) {
      var text = value?.toString() ?? '';
      if (spreadsheetSafe &&
          value is String &&
          RegExp(r'^[\s\u0000]*[=+\-@]').hasMatch(text)) {
        text = "'$text";
      }
      return '"${text.replaceAll('"', '""')}"';
    }

    return Uint8List.fromList(
      utf8.encode(rows.map((row) => row.map(cell).join(',')).join('\r\n')),
    );
  }

  static List<List<String>> decode(Uint8List bytes) {
    if (bytes.length > 2 * 1024 * 1024) {
      throw const FormatException('CSV file is too large.');
    }
    final input = utf8.decode(bytes).replaceFirst('\ufeff', '');
    final rows = <List<String>>[];
    var row = <String>[];
    var value = StringBuffer();
    var quoted = false;
    var afterQuote = false;
    void endCell() {
      row.add(value.toString());
      value = StringBuffer();
      afterQuote = false;
    }

    void endRow() {
      endCell();
      if (row.any((value) => value.isNotEmpty)) rows.add(row);
      row = [];
    }

    for (var index = 0; index < input.length; index++) {
      final char = input[index];
      if (quoted) {
        if (char == '"') {
          if (index + 1 < input.length && input[index + 1] == '"') {
            value.write('"');
            index++;
          } else {
            quoted = false;
            afterQuote = true;
          }
        } else {
          value.write(char);
        }
      } else if (char == ',') {
        endCell();
      } else if (char == '\n' || char == '\r') {
        if (char == '\r' &&
            index + 1 < input.length &&
            input[index + 1] == '\n') {
          index++;
        }
        endRow();
      } else if (afterQuote || (char == '"' && value.isNotEmpty)) {
        throw const FormatException('Invalid CSV quoting.');
      } else if (char == '"') {
        quoted = true;
      } else {
        value.write(char);
      }
    }
    if (quoted) throw const FormatException('Unclosed CSV field.');
    endRow();
    return rows;
  }
}
