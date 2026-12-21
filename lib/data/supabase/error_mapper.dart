import 'dart:async';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/error/app_failure.dart';

AppFailure mapError(Object error) {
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
  if (error is AppFailure) return error;
  if (error is AuthRetryableFetchException) {
    return const AppFailure(
      code: 'NETWORK',
      message: "Can't reach SmartKabari. Check your internet and retry.",
      isRetryable: true,
    );
  }
  if (error is AuthException) {
    final code = error.code ?? 'AUTH';
    final message = switch (code) {
      'invalid_credentials' => 'Email or password is incorrect.',
      'user_already_exists' ||
      'email_exists' =>
        'An account with this email already exists.',
      'weak_password' => 'Choose a stronger password (at least 8 characters).',
      'email_not_confirmed' => 'Confirm your email, then sign in.',
      _ => 'We could not sign you in. Please try again.',
    };
    return AppFailure(code: code, message: message, isRetryable: false);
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

String _message(String code) => switch (code) {
      'BOOKING_ALREADY_TAKEN' =>
        'Another kabariwala accepted this pickup first.',
      'INVALID_STATE' =>
        'This pickup has already moved on. Refresh to see the latest status.',
      'NOT_PARTICIPANT' => "You don't have access to this pickup.",
      'COLLECTOR_NOT_ACTIVE' =>
        'Your collector account is still pending approval.',
      'PRICE_MISSING' =>
        'A reference price is missing for one material. Try again later.',
      'INVALID_QUANTITY' =>
        'Check the weights. Each material needs a valid amount.',
      'INVALID_SLOT' ||
      'INVALID_DATE' =>
        'Choose a pickup date within the next 14 days.',
      'PHONE_INVALID' =>
        'Enter a valid Pakistani mobile number (03XX XXXXXXX).',
      '23505' => 'That material is already in this pickup.',
      'PGRST301' || 'JWT' => 'Your session expired. Please sign in again.',
      '401' || 'AUTH' => 'Email or password is incorrect.',
      'NETWORK' ||
      'TIMEOUT' =>
        "Can't reach SmartKabari. Check your internet and retry.",
      _ => 'Something went wrong. Please retry.'
    };
