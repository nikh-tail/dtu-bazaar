/// Compile-time environment configuration loaded via `--dart-define-from-file`.
///
/// Never store `service_role` keys or Google OAuth client secrets in the app.
abstract final class EnvConfig {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const String googleWebClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  /// Returns a list of missing or placeholder configuration keys.
  static List<String> get missingKeys {
    final missing = <String>[];
    if (supabaseUrl.trim().isEmpty || supabaseUrl.contains('YOUR_')) {
      missing.add('SUPABASE_URL');
    }
    if (supabasePublishableKey.trim().isEmpty ||
        supabasePublishableKey.contains('YOUR_')) {
      missing.add('SUPABASE_PUBLISHABLE_KEY');
    }
    if (googleWebClientId.trim().isEmpty ||
        googleWebClientId.contains('YOUR_')) {
      missing.add('GOOGLE_WEB_CLIENT_ID');
    }
    return missing;
  }

  static bool get isConfigured => missingKeys.isEmpty;

  static void assertConfigured() {
    final missing = missingKeys;
    if (missing.isNotEmpty) {
      throw StateError(
        'Missing required configuration: ${missing.join(', ')}.\n'
        'Copy env.example.json to env.json, fill in your keys, and run with:\n'
        'flutter run --dart-define-from-file=env.json',
      );
    }
  }
}
