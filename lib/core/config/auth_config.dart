/// Auth deep-link and email redirect configuration shared by the app and
/// the Android manifest intent-filter.
abstract final class AuthConfig {
  static const scheme = 'smartkabari';
  static const callbackHost = 'auth-callback';

  /// Custom-scheme callback registered in Supabase Auth redirect URLs.
  static const emailRedirectTo = '$scheme://$callbackHost';

  /// Whether confirmation and recovery emails include a 6-digit code
  /// (`{{ .Token }}`) that can be typed inside the app.
  ///
  /// Off by default: on the Supabase Free plan with the built-in mailer the
  /// auth email templates are locked to the default link-only versions
  /// (`{{ .ConfirmationURL }}`). The app therefore treats the email link
  /// opened on the same phone as the primary flow. Enable the code entry
  /// with `--dart-define=AUTH_EMAIL_OTP=true` after configuring custom SMTP
  /// and adding `{{ .Token }}` to both email templates.
  static const bool emailOtpEnabled = bool.fromEnvironment('AUTH_EMAIL_OTP');
}
