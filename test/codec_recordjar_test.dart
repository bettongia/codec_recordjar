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

// From: <https://datatracker.ietf.org/doc/draft-phillips-record-jar/>
// Section "3. Examples"
import 'package:betto_codec_recordjar/betto_codec_recordjar.dart'
    show
        recordJarDecode,
        RecordJarFormatException,
        recordJar,
        recordJarEncode,
        RecordJarCodec,
        RecordJarEncoder,
        recordJarStringEncode;
import 'package:betto_common/string.dart' show StringList;
import 'package:collection/collection.dart' show MapEquality;
import 'package:test/test.dart';

const planetsJar = r'''
Planet: Mercury
Orbital-Radius: 57,910,000 km
Diameter: 4,880 km
Mass: 3.30e23 kg
%%
Planet: Venus
Orbital-Radius: 108,200,000 km
Diameter: 12,103.6 km
Mass: 4.869e24 kg
%%
Planet: Earth
Orbital-Radius: 149,600,000 km
Diameter: 12,756.3 km
Mass: 5.972e24 kg
Moons: Luna
''';

const planetsJarClosing = r'''
Planet: Mercury
Orbital-Radius: 57,910,000 km
Diameter: 4,880 km
Mass: 3.30e23 kg
%%
Planet: Venus
Orbital-Radius: 108,200,000 km
Diameter: 12,103.6 km
Mass: 4.869e24 kg
%%
Planet: Earth
Orbital-Radius: 149,600,000 km
Diameter: 12,756.3 km
Mass: 5.972e24 kg
Moons: Luna
%%
''';

const noRecords = r'''
%%



%%
%% I am a comment

%%
''';

const languageTags = r'''%%
Type: language
Subtag: ia
Description: Interlingua (International Auxiliary Language \
  Association)
Added: 2005-08-16
%%
Type: language
Subtag: id
Description: Indonesian
Added: 2005-08-16
Suppress-Script: Latn
%%
Type: language
Subtag: nb
Description: Norwegian Bokm&#xE5;l
Added: 2005-08-16
Suppress-Script: Latn
%%
''';

void main() {
  group('decode', () {
    test('empty', () async {
      final records = [];
      final data = recordJarDecode('');
      for (var entry in data) {
        records.add(entry);
      }
      expect(records.length, 0);
    });

    test('File with no records', () async {
      var records = [];
      var data = recordJarDecode(noRecords);
      for (var entry in data) {
        records.add(entry);
      }
      expect(records.length, 0);
    });

    test('No key or value', () async {
      var input = r'my voice is my password';

      expect(
        () => recordJarDecode(input).first,
        throwsA(isA<RecordJarFormatException>()),
      );
    });

    test('No key', () async {
      var input = r':value';

      expect(
        () => recordJarDecode(input).first,
        throwsA(isA<RecordJarFormatException>()),
      );
    });

    test('Empty value string', () async {
      var input = r'key:';

      expect(
        () => recordJarDecode(input).first,
        throwsA(isA<RecordJarFormatException>()),
      );
    });

    test('Empty value string with continuation', () async {
      // See figure 4 in:
      // https://datatracker.ietf.org/doc/html/draft-phillips-record-jar-02#section-2.1
      var input = r'''
%%
SomeText:               \
                        \
                        \
%%
''';

      expect(
        () => recordJarDecode(input).first,
        throwsA(isA<RecordJarFormatException>()),
      );
    });

    test('Bad encoding', () async {
      var input =
          '%%encoding: ASCII\n'
          '$planetsJar';

      expect(
        () => recordJarDecode(input).first,
        throwsA(isA<RecordJarFormatException>()),
      );
    });

    test('UTF-8 encoding', () async {
      final records = [];
      var input =
          '%%encoding: UTF-8\n'
          '$planetsJar';
      final data = recordJarDecode(input);
      for (var entry in data) {
        records.add(entry);
      }
      expect(records.length, 3);
    });

    test('Canonical example', () async {
      final records = [];
      final data = recordJarDecode(planetsJar);
      for (var entry in data) {
        records.add(entry);
      }
      expect(records.length, 3);
    });

    test('Canonical example with closing tags', () async {
      final records = [];
      final data = recordJarDecode(planetsJarClosing);
      for (var entry in data) {
        records.add(entry);
      }
      expect(records.length, 3);
    });

    test('Line continuation', () async {
      var input = [
        r'Description: Interlingua (International Auxiliary Language \',
        'Association)',
      ].join('\n');
      var records = [];
      for (var entry in recordJarDecode(input)) {
        records.add(entry);
      }
      expect(records.length, 1);
      expect(
        records[0]['Description'].toString(),
        'Interlingua (International Auxiliary Language Association)',
      );
    });

    test('Line folding', () async {
      var input = [
        'Description: Interlingua (International Auxiliary Language',
        '  Association)',
      ].join('\n');
      var records = [];
      for (var entry in recordJarDecode(input)) {
        records.add(entry);
      }
      expect(records.length, 1);
      expect(
        records[0]['Description'].toString(),
        'Interlingua (International Auxiliary Language Association)',
      );
    });

    test('IANA record', () async {
      final input = [
        '%%',
        'Type: region',
        'Subtag: GB',
        'Description: United Kingdom',
        'Added: 2005-10-16',
        'Comments: as of 2006-03-29 GB no longer includes the Channel Islands and',
        '  Isle of Man; see GG, JE, IM',
        '%%',
      ].join('\n');
      var records = [];
      for (var entry in recordJarDecode(input)) {
        records.add(entry);
      }
      expect(records.length, 1);
      expect(records[0]['Type'].toString(), 'region');
      expect(records[0]['Subtag'].toString(), 'GB');
      expect(records[0]['Description'].toString(), 'United Kingdom');
      expect(records[0]['Added'].toString(), '2005-10-16');
      expect(
        records[0]['Comments'].toString(),
        'as of 2006-03-29 GB no longer includes the Channel Islands and'
        ' Isle of Man; see GG, JE, IM',
      );
    });

    test('Section 3 Example ', () async {
      // See: https://datatracker.ietf.org/doc/html/draft-phillips-record-jar-02#section-3
      var records = [];
      var data = recordJarDecode(languageTags);
      for (var entry in data) {
        records.add(entry);
      }
      expect(records.length, 3);

      var expectedRecord = {
        'Type': StringList.fromString('language'),
        'Subtag': StringList.fromString('ia'),
        'Description': StringList.fromString(
          'Interlingua (International Auxiliary Language Association)',
        ),
        'Added': StringList.fromString('2005-08-16'),
      };

      expect(
        records.any((record) => MapEquality().equals(record, expectedRecord)),
        isTrue,
      );
    });

    test('Multiple continuations', () async {
      var input = r'''
SomeField : This is some running text \
  that is continued on several lines \
  and which preserves spaces between \
  the words.
%%
AnotherExample: There are three spaces   \
between 'spaces' and 'between' in this record.
%%
SwallowingExample: There are no spaces between \
      the numbers one and two in this example 1\
      2.
%%
''';
      List<Map<String, StringList>> records = [];

      var data = recordJarDecode(input);
      for (var entry in data) {
        records.add(entry);
      }

      expect(records.length, 3);

      for (var r in records) {
        if (r.containsKey('SomeField')) {
          expect(
            r['SomeField'].toString(),
            'This is some running text '
            'that is continued on several lines '
            'and which preserves spaces between '
            'the words.',
          );
        } else if (r.containsKey('AnotherExample')) {
          expect(
            r['AnotherExample'].toString(),
            'There are three spaces   '
            "between 'spaces' and 'between' in this record.",
          );
        } else if (r.containsKey('SwallowingExample')) {
          expect(
            r['SwallowingExample'].toString(),
            'There are no spaces between the numbers one and two in this example 12.',
          );
        }
      }
    });

    test('Comments in a record', () async {
      // See: https://datatracker.ietf.org/doc/html/draft-phillips-record-jar-02#section-3
      var input = r'''%%
Type: language
%% blah blah blah
Subtag: ia
%% Oh boy a line continuation
Description: Interlingua (International Auxiliary Language \
  Association)
Added: 2005-08-16
%%
''';
      var records = [];

      var data = recordJarDecode(input);
      for (var entry in data) {
        records.add(entry);
      }

      expect(records.length, 3);

      var expectedRecord = {
        'Description': StringList.fromString(
          'Interlingua (International Auxiliary Language Association)',
        ),
        'Added': StringList.fromString('2005-08-16'),
      };

      expect(MapEquality().equals(records[2], expectedRecord), isTrue);
    });

    test('Multiple values', () async {
      var input = r'''
Type: language
Subtag: cu
Description: Church Slavic
Description: Church Slavonic
Description: Old Bulgarian
Description: Old Church Slavonic
Description: Old Slavonic
Added: 2005-10-16
''';
      var records = [];

      var data = recordJarDecode(input);
      for (var entry in data) {
        records.add(entry);
      }

      expect(records.length, 1);
    });
  });
  group('encode strings', () {
    test('empty', () async {
      final input = <Map<String, String>>[];
      final jar = recordJar.encodeStrings(input);
      expect(jar, equals(''));
    });

    test('multiple - stringlist', () async {
      final input = <Map<String, StringList>>[
        {
          'Planet': StringList('Mercury'),
          'Orbital-Radius': StringList('57,910,000 km'),
          'Diameter': StringList('4,880 km'),
          'Mass': StringList('3.30e23 kg'),
        },
        {
          'Planet': StringList('Venus'),
          'Orbital-Radius': StringList('108,200,000 km'),
          'Diameter': StringList('12,103.6 km'),
          'Mass': StringList('4.869e24 kg'),
        },
        {
          'Planet': StringList('Earth'),
          'Orbital-Radius': StringList('149,600,000 km'),
          'Diameter': StringList('12,756.3 km'),
          'Mass': StringList('5.972e24 kg'),
          'Moons': StringList('Luna'),
        },
      ];

      final recordJar = recordJarEncode(input);
      expect(recordJar, equals(planetsJarClosing));
      expect(RecordJarCodec().encode(input), equals(planetsJarClosing));
      expect(RecordJarEncoder().convert(input), equals(planetsJarClosing));
    });

    test('multiple - strings', () async {
      final input = <Map<String, String>>[
        {
          'Planet': 'Mercury',
          'Orbital-Radius': '57,910,000 km',
          'Diameter': '4,880 km',
          'Mass': '3.30e23 kg',
        },
        {
          'Planet': 'Venus',
          'Orbital-Radius': '108,200,000 km',
          'Diameter': '12,103.6 km',
          'Mass': '4.869e24 kg',
        },
        {
          'Planet': 'Earth',
          'Orbital-Radius': '149,600,000 km',
          'Diameter': '12,756.3 km',
          'Mass': '5.972e24 kg',
          'Moons': 'Luna',
        },
      ];

      final recordJar = recordJarStringEncode(input);
      expect(recordJar, equals(planetsJarClosing));
      expect(RecordJarCodec().encodeStrings(input), equals(planetsJarClosing));
      expect(
        RecordJarEncoder().convertStrings(input),
        equals(planetsJarClosing),
      );
    });
  });
}
