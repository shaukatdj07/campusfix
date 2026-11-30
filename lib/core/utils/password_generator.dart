import 'dart:math';

abstract final class PasswordGenerator {
  // Ambiguous characters (0, O, 1, l, I) are left out.
  static const String _chars =
      'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789';
  static final Random _random = Random.secure();

  static String generate([int length = 12]) => List.generate(
        length,
        (_) => _chars[_random.nextInt(_chars.length)],
      ).join();
}
