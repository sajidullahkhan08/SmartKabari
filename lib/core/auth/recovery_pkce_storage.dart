import 'package:supabase_flutter/supabase_flutter.dart';

/// Remembers that the PKCE exchange currently being handled belongs to a
/// password-recovery link.
///
/// Supabase can exchange a cold-start deep link during `Supabase.initialize`,
/// before the widget tree subscribes to auth events. This flag lets the app
/// still open the set-new-password screen in that case.
abstract final class PasswordRecoverySignal {
  static bool _pending = false;

  /// True when a recovery link was exchanged before listeners attached.
  static bool get pending => _pending;

  static void markPending() => _pending = true;

  static void clear() => _pending = false;
}

/// PKCE storage wrapper that flags recovery exchanges at the moment GoTrue
/// reads the stored code verifier, before the exchange completes.
///
/// `resetPasswordForEmail` stores the verifier as
/// `<verifier>/<AuthChangeEvent.passwordRecovery.name>`; sign-up and magic
/// links store it without that suffix.
class RecoveryAwarePkceStorage extends GotrueAsyncStorage {
  RecoveryAwarePkceStorage({GotrueAsyncStorage? inner})
      : _inner = inner ?? SharedPreferencesGotrueAsyncStorage();

  final GotrueAsyncStorage _inner;
  static final _recoverySuffix = '/${AuthChangeEvent.passwordRecovery.name}';

  @override
  Future<String?> getItem({required String key}) async {
    final value = await _inner.getItem(key: key);
    if (value != null &&
        key.endsWith('-code-verifier') &&
        value.endsWith(_recoverySuffix)) {
      PasswordRecoverySignal.markPending();
    }
    return value;
  }

  @override
  Future<void> setItem({required String key, required String value}) =>
      _inner.setItem(key: key, value: value);

  @override
  Future<void> removeItem({required String key}) => _inner.removeItem(key: key);
}
