import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../domain/enums.dart';
import '../../../domain/models/profile.dart';

final authControllerProvider =
    AsyncNotifierProvider<AuthController, Profile?>(AuthController.new);

/// Busy flag for sign-in/sign-up form submissions. Kept separate from
/// [authControllerProvider] so a failed attempt never replaces the router.
final authActionProvider = StateProvider<bool>((ref) => false);

/// Convenience view of the signed-in profile for screens.
final currentProfileProvider =
    Provider<AsyncValue<Profile?>>((ref) => ref.watch(authControllerProvider));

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

  Future<AppFailure?> signUp({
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
      final hasSession = await ref.read(authRepositoryProvider).signUp(
        email: email.trim(),
        password: password,
        metadata: {
          'full_name': fullName.trim(),
          'phone': phone.trim(),
          'city': city,
          'area': area,
          'role': role == UserRole.collector ? 'collector' : 'customer',
        },
      );
      if (!hasSession) {
        throw const AppFailure(
          code: 'EMAIL_CONFIRMATION_REQUIRED',
          message: 'Confirm your email, then sign in.',
          isRetryable: false,
        );
      }
      // The auth stream rebuilds this controller and loads the profile.
      return null;
    } catch (error) {
      state = const AsyncData(null);
      return _failure(error);
    } finally {
      action.state = false;
    }
  }

  Future<void> signOut() async {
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
