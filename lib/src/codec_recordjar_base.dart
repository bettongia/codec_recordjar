// Copyright 2026 The Authors. See the AUTHORS file for details.
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//      https://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import 'dart:convert';

import 'package:betto_common/string.dart';

import 'exception.dart';

export 'exception.dart';

const separator = '%%';

/// An instance of the default implementation of the [RecordJarCodec].
///
/// The top-level [recordJarEncode] and [recordJarDecode] functions may be used
/// instead if a local variable shadows the [RecordJarCodec] constant.
const RecordJarCodec recordJar = RecordJarCodec();

/// Converts [entries] to a Record Jar string.
///
/// Convenience function for `recordJar.encode` where the
/// values are just Strings (and not StringLists).
String recordJarStringEncode(List<Map<String, String>> entries) {
  StringBuffer buffer = StringBuffer();

  for (final entry in entries) {
    for (final entry in entry.entries) {
      buffer.writeln('${entry.key}: ${StringList(entry.value)}');
    }
    buffer.writeln(separator);
  }

  return buffer.toString();
}

/// Converts [entries] to a Record Jar string.
///
/// Shorthand for `recordJar.encode`.
/// Useful if a local variable shadows the global [recordJar] constant.
String recordJarEncode(List<Map<String, StringList>> entries) {
  StringBuffer buffer = StringBuffer();

  for (final entry in entries) {
    for (final entry in entry.entries) {
      for (final value in entry.value.toList()) {
        buffer.writeln('${entry.key}: $value');
      }
    }
    buffer.writeln(separator);
  }

  return buffer.toString();
}

/// Parse the lines of a record jar file, yielding each record.
///
/// Yields a [Map] for each record in the jar.
///
/// Only UTF-8 and UTF-16 encoded files are supported.
/// Other encodings will cause a [RecordJarFormatException].
List<Map<String, StringList>> recordJarDecode(String source) {
  int lineNumber = 0;
  Map<String, StringList> record = {};
  String? currentKey, currentValue;
  var continuation = false;

  final List<Map<String, StringList>> entries = [];

  final lines = LineSplitter().convert(source);

  for (final line in lines) {
    lineNumber++;
    final trimmedLine = line.trimRight();

    if (trimmedLine.isEmpty) {
      continue;
    }

    if (lineNumber == 1 && line.startsWith('%%encoding:')) {
      // The very first line can provide the encoding:
      //     `%%encoding:UTF-8`
      // With UTF-8 as the default. This is not defined in TAOUP
      // but is described in draft-phillips-record-jar.
      var (_, value, _) = line.cutFirst(':');
      if (!['UTF-8', 'UTF-16'].contains(value.trim().toUpperCase())) {
        throw RecordJarFormatException(
          RecordJarFormatException.invalidEncodingException(value),
        );
      }
      continue;
    }

    if (trimmedLine.startsWith(separator)) {
      if (record.isNotEmpty) {
        entries.add(record);
      }
      record = {};
      continuation = false;
      continue;
    }

    String checkContinuation(String s) {
      if (s.endsWith(r'\')) {
        continuation = true;
        return s.clipRight(1).trimLeft();
      } else {
        continuation = false;
        return s.trimLeft();
      }
    }

    void concatenateValue(String key, String s) {
      final element = record[key];
      if (element == null) {
        record[key] = StringList.fromString(s);
      } else {
        record[key] = element.concatenate(s);
      }
    }

    if (continuation) {
      // draft-phillips-record-jar allows a backslash (`\`) at the end
      // of a field (line) to both preserve whitespace and indicate that
      // the field value continues on the next line.
      final val = checkContinuation(trimmedLine);
      if (currentKey == null || currentKey.isEmpty) {
        throw RecordJarFormatException(
          RecordJarFormatException.invalidKeyException(lineNumber, trimmedLine),
        );
      }
      concatenateValue(currentKey, val);
      continue;
    } else if (currentKey != null &&
        currentKey.isNotEmpty &&
        trimmedLine.startsWith(' ')) {
      // This is a folded field value - not defined in TAOUP
      // but is described in draft-phillips-record-jar.
      concatenateValue(currentKey, trimmedLine.substring(1));
      continue;
    } else {
      // This is a new field so get the key and value
      var (key, value, found) = trimmedLine.cutFirst(':');
      if (!found) {
        throw RecordJarFormatException(
          RecordJarFormatException.invalidFieldException(
            lineNumber,
            trimmedLine,
          ),
        );
      }
      currentKey = key.trim();

      if (currentKey.isEmpty) {
        throw RecordJarFormatException(
          RecordJarFormatException.invalidKeyException(lineNumber, trimmedLine),
        );
      }

      currentValue = checkContinuation(value);

      if (currentValue.isEmpty) {
        throw RecordJarFormatException(
          RecordJarFormatException.emptyFieldException(lineNumber, line),
        );
      }

      final currentElement = record[currentKey];
      if (currentElement == null) {
        record[currentKey] = StringList.fromString(currentValue);
      } else {
        record[currentKey] = currentElement.add(currentValue);
      }

      continue;
    }
  }

  // Yield the last record (if there is one)
  if (record.isNotEmpty) {
    entries.add(record);
  }

  return entries;
}

/// Codec for Record-Jar records.
final class RecordJarCodec
    extends Codec<List<Map<String, StringList>>, String> {
  const RecordJarCodec();

  @override
  RecordJarEncoder get encoder => RecordJarEncoder();

  @override
  RecordJarDecoder get decoder => RecordJarDecoder();

  @override
  List<Map<String, StringList>> decode(String encoded) =>
      decoder.convert(encoded);

  @override
  String encode(List<Map<String, StringList>> input) => encoder.convert(input);

  String encodeStrings(List<Map<String, String>> input) =>
      recordJarStringEncode(input);
}

final class RecordJarEncoder
    extends Converter<List<Map<String, StringList>>, String> {
  const RecordJarEncoder();

  @override
  String convert(List<Map<String, StringList>> input) {
    return recordJarEncode(input);
  }

  String convertStrings(List<Map<String, String>> input) {
    return recordJarStringEncode(input);
  }
}

final class RecordJarDecoder
    extends Converter<String, List<Map<String, StringList>>> {
  const RecordJarDecoder();

  @override
  List<Map<String, StringList>> convert(String input) {
    return recordJarDecode(input);
  }
}
