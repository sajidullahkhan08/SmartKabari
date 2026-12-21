import 'dart:async';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/auth_config.dart';
import '../../core/connectivity/connectivity_bus.dart';
import '../../core/error/app_failure.dart';

AppFailure mapError(Object error) {
  final failure = _mapError(error);
  ConnectivityBus.instance.reportFailure(failure.code);
  return failure;
}

AppFailure _mapError(Object error) {
  if (error is AppFailure) {
    return error;
  }
  if (error is PostgrestException) {
    final token = error.message.split(RegExp(r'[\s:]')).first;
    // PostgREST puts structured SQL/HTTP codes in `code` (for example 23505
    // and PGRST301), while plpgsql `raise exception` codes arrive as the
    // first token of `message`.
    final code = switch (error.code) {
      '23505' || 'PGRST301' => error.code!,
      _ => token,
    };
    return AppFailure(code: code, message: _message(code), isRetryable: false);
  }
  if (error is AuthException) {
    return mapAuthError(error);
  }
  if (error is SocketException || error is TimeoutException) {
    return const AppFailure(
        code: 'NETWORK',
        message: "Can't reach SmartKabari. Check your internet and retry.",
        isRetryable: true);
  }
  return const AppFailure(
      code: 'UNKNOWN',
      message: 'Something went wrong. Please retry.',
      isRetryable: true);
}

/// Auth-specific messages for the sign-in and sign-up forms.
AppFailure mapAuthError(Object error) {
  final failure = _mapAuthError(error);
  ConnectivityBus.instance.reportFailure(failure.code);
  return failure;
}

AppFailure _mapAuthError(Object error) {
  if (error is AppFailure) return error;
  if (error is AuthRetryableFetchException) {
    return const AppFailure(
      code: 'NETWORK',
      message: "Can't reach SmartKabari. Check your internet and retry.",
      isRetryable: true,
    );
  }
  if (error is AuthException) {
    final code = _authErrorCode(error);
    final message = switch (code) {
      'invalid_credentials' => 'Email or password is incorrect.',
      'user_already_exists' ||
      'email_exists' =>
        'An account with this email already exists.',
      'weak_password' => 'Choose a stronger password (at least 8 characters).',
      'email_not_confirmed' => AuthConfig.emailOtpEnabled
          ? "Your email isn't verified yet. Enter the code from your inbox or resend the email."
          : "Your email isn't verified yet. Open the link in your inbox or resend the email.",
      'otp_expired' || 'invalid_otp' => AuthConfig.emailOtpEnabled
          ? 'That code is incorrect or has expired. Check the digits or request a new code.'
          : 'That link has expired or was already used. Request a new email and try again.',
      'over_email_send_rate_limit' ||
      'over_request_rate_limit' ||
      'rate_limit_exceeded' =>
        'Too many attempts. Wait a minute, then try again.',
      'user_not_found' => "We couldn't find an account with that email.",
      'same_password' => 'Choose a password different from your current one.',
      _ => 'We could not sign you in. Please try again.',
    };
    final retryable = code.contains('rate_limit');
    return AppFailure(code: code, message: message, isRetryable: retryable);
  }
  if (error is SocketException || error is TimeoutException) {
    return const AppFailure(
      code: 'NETWORK',
      message: "Can't reach SmartKabari. Check your internet and retry.",
      isRetryable: true,
    );
  }
  return const AppFailure(
    code: 'UNKNOWN',
    message: 'Something went wrong. Please retry.',
    isRetryable: true,
  );
}

String _authErrorCode(AuthException error) {
  final code = error.code;
  if (code != null && code.isNotEmpty) return code;
  final message = error.message.toLowerCase();
  if (message.contains('expired') ||
      (message.contains('token') && message.contains('invalid'))) {
    return 'otp_expired';
  }
  if (message.contains('rate limit') || message.contains('too many')) {
    return 'over_email_send_rate_limit';
  }
  if (message.contains('not confirmed')) return 'email_not_confirmed';
  return 'AUTH';
}

String _message(String code) => switch (code) {
      'BOOKING_ALREADY_TAKEN' =>
        'Another kabariwala accepted this pickup first.',
      'INVALID_STATE' =>
        'This pickup has already moved on. Refresh to see the latest status.',
      'NOT_PARTICIPANT' => "You don't have access to this pickup.",
      'COLLECTOR_NOT_ACTIVE' =>
        'Your collector account is still pending approval.',
      'FORBIDDEN' => "You don't have permission to do that.",
      'INVALID_ACTION' => "That review action isn't allowed.",
      'INVALID_REASON' ||
      'REASON_REQUIRED' =>
        'Enter a reason between 3 and 300 characters.',
      'NOT_FOUND' =>
        'That account is no longer available. Refresh and try again.',
      'VERIFY_FAILED' =>
        "We couldn't verify that code. Request a new one and try again.",
      'PRICE_MISSING' =>
        'A reference price is missing for one material. Try again later.',
      'INVALID_QUANTITY' =>
        'Check the weights. Each material needs a valid amount.',
      'INVALID_SLOT' ||
      'INVALID_DATE' =>
        'Choose a pickup date within the next 14 days.',
      'PHONE_INVALID' =>
        'Enter a valid Pakistani mobile number (03XX XXXXXXX).',
      'DUPLICATE_LABEL' => 'You already have a saved address with that label.',
      'ADDRESS_LIMIT' => 'You can save up to 10 addresses.',
      'TOO_MANY_REQUESTS' =>
        'You already have several open requests. Wait for a reply or resolve them first.',
      'ALREADY_REQUESTED' => 'An account deletion request is already pending.',
      'INVALID_CATEGORY' => 'Choose a support category.',
      '23505' => 'That material is already in this pickup.',
      'PGRST301' || 'JWT' => 'Your session expired. Please sign in again.',
      '401' || 'AUTH' => 'Email or password is incorrect.',
      'NETWORK' ||
      'TIMEOUT' =>
        "Can't reach SmartKabari. Check your internet and retry.",
      _ => 'Something went wrong. Please retry.'
    };
