/// Minimal auth surface the controller needs, so features never touch
/// `supabase_flutter` directly and tests can drive sign-in without a server.
abstract interface class AuthRepository {
  /// The signed-in user id, if a local session exists.
  String? get currentUserId;

  /// The signed-in user's email, for account-status screens.
  String? get currentEmail;

  /// Emits the user id whenever the local session changes.
  Stream<String?> get userIdChanges;

  /// Emits whenever Supabase exchanges a password-recovery deep link.
  Stream<void> get passwordRecoveryEvents;

  Future<void> signIn({required String email, required String password});

  /// Returns whether Supabase created a session immediately. A null/absent
  /// session means email confirmation is still required.
  Future<bool> signUp({
    required String email,
    required String password,
    required Map<String, dynamic> metadata,
  });

  /// Verifies the six-digit signup code and starts a session on success.
  Future<void> verifySignupOtp({required String email, required String code});

  /// Resends the signup confirmation email (including its OTP).
  Future<void> resendSignupEmail({required String email});

  /// Sends the password-recovery email (including its OTP / deep link).
  Future<void> requestPasswordReset({required String email});

  /// Exchanges the six-digit recovery code for a recovery session.
  Future<void> verifyRecoveryOtp({required String email, required String code});

  /// Sets a new password for the currently signed-in (recovery) session.
  Future<void> updatePassword({required String password});

  Future<void> signOut();
}
