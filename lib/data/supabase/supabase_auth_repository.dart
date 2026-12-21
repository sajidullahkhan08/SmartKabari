import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/auth_config.dart';
import '../../core/error/app_failure.dart';
import '../../domain/repositories/auth_repository.dart';
import 'error_mapper.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);
  final SupabaseClient _client;

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  String? get currentEmail => _client.auth.currentUser?.email;

  @override
  Stream<String?> get userIdChanges =>
      _client.auth.onAuthStateChange.map((event) => event.session?.user.id);

  @override
  Stream<void> get passwordRecoveryEvents => _client.auth.onAuthStateChange
      .where((state) => state.event == AuthChangeEvent.passwordRecovery)
      .map((_) {});

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } catch (error) {
      throw mapAuthError(error);
    }
  }

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required Map<String, dynamic> metadata,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: metadata,
        emailRedirectTo: AuthConfig.emailRedirectTo,
      );
      final user = response.user;
      // With confirmation on, Supabase hides duplicate emails by returning a
      // fake user with no identities and sending no new email.
      if (response.session == null &&
          user != null &&
          user.identities != null &&
          user.identities!.isEmpty) {
        throw const AppFailure(
          code: 'user_already_exists',
          message: 'An account with this email already exists.',
          isRetryable: false,
        );
      }
      return response.session != null;
    } catch (error) {
      throw mapAuthError(error);
    }
  }

  @override
  Future<void> verifySignupOtp({
    required String email,
    required String code,
  }) async {
    try {
      final response = await _client.auth.verifyOTP(
        email: email.trim(),
        token: code.trim(),
        type: OtpType.signup,
      );
      if (response.session == null) {
        throw const AppFailure(
          code: 'VERIFY_FAILED',
          message:
              "We couldn't verify your email. Request a new code and try again.",
          isRetryable: false,
        );
      }
    } catch (error) {
      throw mapAuthError(error);
    }
  }

  @override
  Future<void> resendSignupEmail({required String email}) async {
    try {
      await _client.auth.resend(
        email: email.trim(),
        type: OtpType.signup,
        emailRedirectTo: AuthConfig.emailRedirectTo,
      );
    } catch (error) {
      throw mapAuthError(error);
    }
  }

  @override
  Future<void> requestPasswordReset({required String email}) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: AuthConfig.emailRedirectTo,
      );
    } catch (error) {
      throw mapAuthError(error);
    }
  }

  @override
  Future<void> verifyRecoveryOtp({
    required String email,
    required String code,
  }) async {
    try {
      final response = await _client.auth.verifyOTP(
        email: email.trim(),
        token: code.trim(),
        type: OtpType.recovery,
      );
      if (response.session == null) {
        throw const AppFailure(
          code: 'VERIFY_FAILED',
          message:
              "We couldn't verify that code. Request a new one and try again.",
          isRetryable: false,
        );
      }
    } catch (error) {
      throw mapAuthError(error);
    }
  }

  @override
  Future<void> updatePassword({required String password}) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: password));
    } catch (error) {
      throw mapAuthError(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (error) {
      throw mapAuthError(error);
    }
  }
}
