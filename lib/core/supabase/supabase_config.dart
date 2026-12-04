/// Supabase connection settings, compiled in from `env/dev.json`:
///
///   flutter run --dart-define-from-file=env/dev.json
///
/// Only the project URL and the publishable (anon) key belong here. The
/// secret (service role) key bypasses Row Level Security and must never be
/// shipped in the app.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured =>
      url.startsWith('https://') &&
      anonKey.isNotEmpty &&
      !anonKey.startsWith('sb_secret_');
}
