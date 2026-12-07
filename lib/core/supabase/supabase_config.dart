/// Compile-time Supabase & Google OAuth configuration.
///
/// Provide values via `--dart-define-from-file=.env.json` or individual
/// `--dart-define=KEY=VALUE` flags when running or building the app.
/// When [supabaseUrl] or [supabaseAnonKey] is omitted, Plarita runs in
/// offline-first local mode without throwing at startup.
class SupabaseConfig {
  SupabaseConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _publishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const String _legacyAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String googleWebClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const String googleIosClientId =
      String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  static const String redirectUrl = 'com.plarita.plarita://login-callback/';

  /// Resolves either the newer `SUPABASE_PUBLISHABLE_KEY` or `SUPABASE_ANON_KEY`.
  static String get supabaseAnonKey =>
      _isValidValue(_publishableKey) ? _publishableKey : _legacyAnonKey;

  static bool get isConfigured =>
      _isValidValue(supabaseUrl) && _isValidValue(supabaseAnonKey);

  static bool get hasGoogleClientId => _isValidValue(googleWebClientId);

  static bool _isValidValue(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.startsWith('YOUR-') || trimmed.contains('YOUR-PROJECT-REF')) {
      return false;
    }
    return true;
  }
}
