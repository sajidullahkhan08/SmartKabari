import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/auth_config.dart';
import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../domain/enums.dart';
import '../../../domain/models/profile.dart';

final authControllerProvider =
    AsyncNotifierProvider<AuthController, Profile?>(AuthController.new);

/// Whether email confirmation/recovery also delivers a 6-digit code that can
/// be typed in the app. False by default (free-plan link-only templates).
final emailOtpEnabledProvider =
    Provider<bool>((ref) => AuthConfig.emailOtpEnabled);

/// Busy flag for sign-in/sign-up form submissions. Kept separate from
/// [authControllerProvider] so a failed attempt never replaces the router.
final authActionProvider = StateProvider<bool>((ref) => false);

/// True while a password-recovery session is active (OTP verified or a
/// recovery deep link was exchanged). The router keeps the user on the
/// set-new-password page until they finish or cancel.
final passwordRecoveryActiveProvider = StateProvider<bool>((ref) => false);

/// Convenience view of the signed-in profile for screens.
final currentProfileProvider =
    Provider<AsyncValue<Profile?>>((ref) => ref.watch(authControllerProvider));

/// Result of a sign-up attempt.
sealed class SignUpResult {
  const SignUpResult();
}

/// Supabase returned a session immediately; the router can move on.
final class SignUpSignedIn extends SignUpResult {
  const SignUpSignedIn();
}

/// Email confirmation is on and a six-digit code was sent to [email].
final class SignUpNeedsVerification extends SignUpResult {
  const SignUpNeedsVerification(this.email);
  final String email;
}

/// Sign-up failed with a user-safe mapped failure.
final class SignUpFailed extends SignUpResult {
  const SignUpFailed(this.failure);
  final AppFailure failure;
}

class AuthController extends AsyncNotifier<Profile?> {
  @override
  Future<Profile?> build() async {
    final userId = await ref.watch(authSessionProvider.future);
    if (userId == null) return null;
    return ref.watch(profileRepositoryProvider).fetchMyProfile();
  }

  Future<AppFailure?> signIn(String email, String password) async {
    // Capture the action notifier before awaiting: a successful sign-in
    // changes the auth session, which rebuilds this controller and makes
    // further `ref` calls on this instance invalid until the rebuild.
    final action = ref.read(authActionProvider.notifier);
    action.state = true;
    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: email.trim(), password: password);
      // The auth stream rebuilds this controller and loads the profile.
      return null;
    } catch (error) {
      // Keep the router mounted and the form state intact so the mapped
      // failure message can be shown under the form.
      state = const AsyncData(null);
      return _failure(error);
    } finally {
      action.state = false;
    }
  }

  Future<SignUpResult> signUp({
    required String fullName,
    required String phone,
    required String email,
    required String password,
    required UserRole role,
    String city = 'Islamabad',
    String? area,
  }) async {
    final action = ref.read(authActionProvider.notifier);
    action.state = true;
    try {
      final trimmedEmail = email.trim();
      final hasSession = await ref.read(authRepositoryProvider).signUp(
        email: trimmedEmail,
        password: password,
        metadata: {
          'full_name': fullName.trim(),
          'phone': phone.trim(),
          'city': city,
          'area': area,
          'role': role == UserRole.collector ? 'collector' : 'customer',
        },
      );
      if (!hasSession) return SignUpNeedsVerification(trimmedEmail);
      // The auth stream rebuilds this controller and loads the profile.
      return const SignUpSignedIn();
    } catch (error) {
      state = const AsyncData(null);
      return SignUpFailed(_failure(error));
    } finally {
      action.state = false;
    }
  }

  /// Verifies the six-digit sign-up code. On success the session stream
  /// rebuilds this controller and the router leaves the auth screens.
  Future<AppFailure?> verifySignupOtp(String email, String code) async {
    try {
      await ref
          .read(authRepositoryProvider)
          .verifySignupOtp(email: email.trim(), code: code.trim());
      return null;
    } catch (error) {
      return _failure(error);
    }
  }

  Future<AppFailure?> resendSignupEmail(String email) async {
    try {
      await ref
          .read(authRepositoryProvider)
          .resendSignupEmail(email: email.trim());
      return null;
    } catch (error) {
      return _failure(error);
    }
  }

  Future<AppFailure?> requestPasswordReset(String email) async {
    try {
      await ref
          .read(authRepositoryProvider)
          .requestPasswordReset(email: email.trim());
      return null;
    } catch (error) {
      return _failure(error);
    }
  }

  /// Exchanges the six-digit recovery code. The recovery flag is raised
  /// before the session event arrives so the router does not send the user
  /// straight to their home screen before they choose a new password.
  Future<AppFailure?> verifyRecoveryOtp(String email, String code) async {
    final recovery = ref.read(passwordRecoveryActiveProvider.notifier);
    final wasActive = recovery.state;
    recovery.state = true;
    try {
      await ref
          .read(authRepositoryProvider)
          .verifyRecoveryOtp(email: email.trim(), code: code.trim());
      return null;
    } catch (error) {
      if (!wasActive) recovery.state = false;
      return _failure(error);
    }
  }

  Future<AppFailure?> updatePassword(String password) async {
    try {
      await ref.read(authRepositoryProvider).updatePassword(password: password);
      ref.read(passwordRecoveryActiveProvider.notifier).state = false;
      await refresh();
      return null;
    } catch (error) {
      return _failure(error);
    }
  }

  /// Leaves password recovery and returns to the sign-in screen.
  Future<void> cancelPasswordRecovery() async {
    ref.read(passwordRecoveryActiveProvider.notifier).state = false;
    final auth = ref.read(authRepositoryProvider);
    if (auth.currentUserId != null) {
      await auth.signOut();
    }
    state = const AsyncData(null);
  }

  Future<void> signOut() async {
    ref.read(passwordRecoveryActiveProvider.notifier).state = false;
    await ref.read(authRepositoryProvider).signOut();
    state = const AsyncData(null);
  }

  Future<void> refresh() async {
    final userId = ref.read(authRepositoryProvider).currentUserId;
    if (userId == null) {
      state = const AsyncData(null);
      return;
    }
    if (state.hasError || !state.hasValue) {
      state = const AsyncLoading<Profile?>().copyWithPrevious(state);
    }
    state = await AsyncValue.guard(
        () => ref.read(profileRepositoryProvider).fetchMyProfile());
  }

  AppFailure _failure(Object error) => error is AppFailure
      ? error
      : const AppFailure(
          code: 'UNKNOWN',
          message: 'Something went wrong. Please retry.',
          isRetryable: true,
        );
}
