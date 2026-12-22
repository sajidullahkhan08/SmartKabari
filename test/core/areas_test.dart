import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/config/areas.dart';

void main() {
  group('Areas dataset', () {
    test('every group has an id, label, hint and entries', () {
      expect(Areas.groups, isNotEmpty);
      final ids = <String>{};
      for (final group in Areas.groups) {
        expect(group.id.trim(), isNotEmpty);
        expect(ids.add(group.id), isTrue, reason: 'duplicate id ${group.id}');
        expect(group.label.trim(), isNotEmpty);
        expect(group.hint.trim(), isNotEmpty);
        expect(group.areas, isNotEmpty, reason: 'empty group ${group.id}');
      }
    });

    test('canonical names are unique, non-empty and fit the 2..64 rule', () {
      final seen = <String>{};
      for (final group in Areas.groups) {
        for (final entry in group.areas) {
          final name = entry.name;
          expect(name, name.trim(), reason: 'untrimmed "$name"');
          expect(name.length, greaterThanOrEqualTo(2), reason: name);
          expect(name.length, lessThanOrEqualTo(64), reason: name);
          expect(seen.add(name), isTrue, reason: 'duplicate "$name"');
        }
      }
      expect(Areas.all, hasLength(seen.length));
      expect(Areas.all.length, greaterThan(250));
    });

    test('covers the known anchor areas', () {
      for (final anchor in const [
        'G-11',
        'F-10',
        'Bani Gala',
        'DHA Islamabad Phase II',
        'Bhara Kahu',
        'D-12',
        'I-10',
        'G-11/3',
        'Tarlai Kalan',
        'Bahria Town Islamabad Phase 4',
        'Gulberg Greens',
      ]) {
        expect(Areas.all, contains(anchor));
      }
    });

    test('groupFor finds the owning group and null for custom names', () {
      expect(Areas.groupFor('G-11')?.id, 'sectors-gh');
      expect(Areas.groupFor('Bani Gala')?.id, 'rural');
      expect(Areas.groupFor('My Custom Locality'), isNull);
    });
  });

  group('Areas.search', () {
    test('normalises case, spaces and hyphens', () {
      expect(normalizeArea('G-11/3'), 'g113');
      expect(normalizeArea('  DHA Phase II '), 'dhaphaseii');
      expect(Areas.search('').isEmpty, isTrue);
      expect(Areas.search('   ').isEmpty, isTrue);
    });

    test('g11 ranks G-11 first', () {
      final results = Areas.search('g11');
      expect(results.first.name, 'G-11');
    });

    test('bhara finds Bhara Kahu', () {
      final results = Areas.search('bhara');
      expect(results.first.name, 'Bhara Kahu');
    });

    test('dha 2 and phase 2 include DHA Islamabad Phase II', () {
      final byDha = Areas.search('dha 2');
      expect(byDha.first.name, 'DHA Islamabad Phase II');

      final byPhase = Areas.search('phase 2');
      expect(
        byPhase.map((entry) => entry.name),
        contains('DHA Islamabad Phase II'),
      );
    });

    test('unknown queries return no results', () {
      expect(Areas.search('zzzznotanarea'), isEmpty);
    });

    test('limit caps the number of results', () {
      final results = Areas.search('a', limit: 5);
      expect(results.length, lessThanOrEqualTo(5));
    });
  });
}
