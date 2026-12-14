/// Build-time configuration. Values come from --dart-define and are never
/// committed. See README.md for how to run the app.
class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Deep link used by Google and Apple sign-in to return to the app.
  static const authRedirect = 'app.fahm://login-callback';

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
