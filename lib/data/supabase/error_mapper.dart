import 'dart:async';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/error/app_failure.dart';

AppFailure mapError(Object error) {
  if (error is AppFailure) {
    return error;
  }
  if (error is PostgrestException) {
    final code = error.message.split(RegExp(r'[\s:]')).first;
    return AppFailure(code: code, message: _message(code), isRetryable: false);
  }
  if (error is AuthException) {
    return AppFailure(
        code: 'AUTH',
        message: _message(error.statusCode ?? 'AUTH'),
        isRetryable: false);
  }
  if (error is SocketException || error is TimeoutException) {
    return const AppFailure(
        code: 'NETWORK',
        message: 'Check your connection and try again.',
        isRetryable: true);
  }
  return const AppFailure(
      code: 'UNKNOWN', message: 'Something went wrong.', isRetryable: true);
}

String _message(String code) => switch (code) {
      'BOOKING_ALREADY_TAKEN' => 'Another kabariwala took this one.',
      'COLLECTOR_NOT_ACTIVE' => 'Your account is not active yet.',
      'PRICE_MISSING' =>
        'A reference price is unavailable. Please try again later.',
      'INVALID_STATE' => 'This pickup already moved on.',
      'INVALID_QUANTITY' => 'Check the entered quantities and try again.',
      'PHONE_INVALID' => 'Enter a valid Pakistani mobile number.',
      '401' || 'AUTH' => 'Email or password is incorrect.',
      'NETWORK' || 'TIMEOUT' => 'Check your connection and try again.',
      _ => 'Something went wrong.'
    };
