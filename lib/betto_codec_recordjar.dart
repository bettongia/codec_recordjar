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

/// Codec for Record-Jar records.
///
/// Format is described in TAOUP:
/// Raymond, E., "The Art of Unix Programming", 2003, isbn:0-13-142901-9.
///
/// An online version is available at:
///   <http://www.catb.org/~esr/writings/taoup/html/ch05s02.html#id2906931>
///
/// The record jar format uses `%%` to separate records. Each record is a set
/// of key/value pairs.
///
/// The example below is an excerpt from the
/// [IANA Language Subtag Registry](https://www.iana.org/assignments/language-subtag-registry/language-subtag-registry):
///
/// ```
/// %%
/// Type: language
/// Subtag: ase
/// Description: American Sign Language
/// Added: 2009-07-29
/// %%
/// Type: language
/// Subtag: asf
/// Description: Auslan
/// Description: Australian Sign Language
/// Added: 2009-07-29
/// ```
///
/// [Section 3 of RFC 5646](https://www.rfc-editor.org/rfc/rfc5646#section-3)
/// describes the use of the record-jar format in the IANA Language Subtag
/// Registry.
///
/// See also:
/// [draft-phillips-record-jar](https://datatracker.ietf.org/doc/draft-phillips-record-jar/)
/// but note that that format uses `%%` as a record separator
library;

export 'src/codec_recordjar_base.dart';
