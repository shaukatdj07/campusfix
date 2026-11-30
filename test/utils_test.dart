import 'package:campusfix/core/utils/slug.dart';
import 'package:campusfix/core/utils/ticket_id_generator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TicketIdGenerator', () {
    test('uses CF, the year and 6 unambiguous characters', () {
      final id = TicketIdGenerator.generate(now: DateTime(2026, 11, 20));
      expect(id, matches(RegExp(r'^CF2026[ABCDEFGHJKMNPQRSTUVWXYZ2-9]{6}$')));
    });

    test('does not repeat in a small sample', () {
      final ids = {for (var i = 0; i < 200; i++) TicketIdGenerator.generate()};
      expect(ids.length, 200);
    });
  });

  group('Slug', () {
    test('lowercases and joins words with dashes', () {
      expect(Slug.from('IT and WiFi'), 'it-and-wifi');
    });

    test('trims punctuation at the edges', () {
      expect(Slug.from('  Labs!! '), 'labs');
    });

    test('is empty when nothing usable remains', () {
      expect(Slug.from('***'), '');
    });
  });
}
