import 'dart:math';

/// Ticket ids look like CF2026K7M3QX: "CF", the year, then 6 characters.
/// Ambiguous characters (0, O, 1, I, L) are left out.
abstract final class TicketIdGenerator {
  static const String _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static final Random _random = Random.secure();

  static String generate({DateTime? now}) {
    final year = (now ?? DateTime.now()).year;
    final suffix = List.generate(
      6,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    ).join();
    return 'CF$year$suffix';
  }
}
