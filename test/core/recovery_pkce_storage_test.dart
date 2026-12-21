import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/auth/recovery_pkce_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MemoryStorage extends GotrueAsyncStorage {
  final Map<String, String> values = {};

  @override
  Future<String?> getItem({required String key}) async => values[key];

  @override
  Future<void> setItem({required String key, required String value}) async {
    values[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async {
    values.remove(key);
  }
}

void main() {
  const verifierKey = 'supabase.auth.token-code-verifier';

  setUp(PasswordRecoverySignal.clear);
  tearDown(PasswordRecoverySignal.clear);

  test('flags a recovery code verifier when it is read for exchange', () async {
    final memory = _MemoryStorage();
    final storage = RecoveryAwarePkceStorage(inner: memory);
    await storage.setItem(
      key: verifierKey,
      value: 'verifier-value/${AuthChangeEvent.passwordRecovery.name}',
    );

    final value = await storage.getItem(key: verifierKey);

    expect(value, contains('verifier-value'));
    expect(PasswordRecoverySignal.pending, isTrue);
  });

  test('does not flag a normal sign-up code verifier', () async {
    final memory = _MemoryStorage();
    final storage = RecoveryAwarePkceStorage(inner: memory);
    await storage.setItem(key: verifierKey, value: 'verifier-value');

    await storage.getItem(key: verifierKey);

    expect(PasswordRecoverySignal.pending, isFalse);
  });

  test('delegates removal to the wrapped storage', () async {
    final memory = _MemoryStorage();
    final storage = RecoveryAwarePkceStorage(inner: memory);
    await storage.setItem(key: verifierKey, value: 'verifier-value');

    await storage.removeItem(key: verifierKey);

    expect(await storage.getItem(key: verifierKey), isNull);
  });
}
