// Copyright 2026 The Authors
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

/// Exception thrown when parsing a record jar file.
class RecordJarFormatException implements Exception {
  final String message;

  RecordJarFormatException(this.message);

  /// i18n message for invalid field value.
  static String emptyFieldException(int lineNumber, String line) =>
      'field is empty (line $lineNumber): $line';

  /// i18n message for invalidly encoded input.
  static String invalidEncodingException(String value) =>
      'not a valid encoding: $value. Must be UTF-8 or UTF-16';

  /// i18n message for invalid field value.
  static String invalidFieldException(int lineNumber, String line) =>
      'not a valid field (line $lineNumber): $line';

  /// i18n message for missing key.
  static String invalidKeyException(int lineNumber, String line) =>
      'empty key (line $lineNumber): $line';
}
