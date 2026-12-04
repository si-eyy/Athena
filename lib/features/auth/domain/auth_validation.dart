/// Client-side checks for the auth forms. The server checks again; these
/// only catch typos before a round trip.
abstract final class AuthValidation {
  /// The app asks for more than Supabase's default minimum of 6.
  static const int minPasswordLength = 8;

  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  /// Supabase email codes are 6 digits by default and up to 10 if the
  /// project changes the length.
  static final RegExp _code = RegExp(r'^\d{6,10}$');

  static String normalizeEmail(String raw) => raw.trim().toLowerCase();

  static bool isValidEmail(String raw) => _email.hasMatch(raw.trim());

  static bool isValidPassword(String raw) => raw.length >= minPasswordLength;

  static String normalizeCode(String raw) => raw.replaceAll(RegExp(r'\s'), '');

  static bool isValidCode(String raw) => _code.hasMatch(normalizeCode(raw));
}
