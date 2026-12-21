/// Auth deep-link and email redirect configuration shared by the app and
/// the Android manifest intent-filter.
abstract final class AuthConfig {
  static const scheme = 'smartkabari';
  static const callbackHost = 'auth-callback';

  /// Custom-scheme callback registered in Supabase Auth redirect URLs.
  static const emailRedirectTo = '$scheme://$callbackHost';
}
