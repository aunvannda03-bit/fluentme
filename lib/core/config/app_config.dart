/// Build-time configuration, supplied with `--dart-define-from-file=env.json`.
///
/// Only the Supabase URL and its public (publishable/anon) key ever reach the
/// app. AI provider keys and the service-role key live only in Supabase Edge
/// Function secrets.
abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get backendConfigured =>
      supabaseUrl.startsWith('https://') && supabaseKey.isNotEmpty;
}
