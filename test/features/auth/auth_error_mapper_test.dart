import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/data/supabase/error_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('mapAuthError', () {
    test('passes an AppFailure through untouched', () {
      const failure = AppFailure(
        code: 'EMAIL_CONFIRMATION_REQUIRED',
        message: 'Confirm your email, then sign in.',
        isRetryable: false,
      );
      expect(mapAuthError(failure), same(failure));
    });

    test('maps the common Supabase auth codes', () {
      expect(
        mapAuthError(const AuthException('x', code: 'invalid_credentials'))
            .message,
        'Email or password is incorrect.',
      );
      expect(
        mapAuthError(const AuthException('x', code: 'user_already_exists'))
            .message,
        'An account with this email already exists.',
      );
      expect(
        mapAuthError(const AuthException('x', code: 'weak_password')).message,
        'Choose a stronger password (at least 8 characters).',
      );
      expect(
        mapAuthError(const AuthException('x', code: 'email_not_confirmed'))
            .message,
        "Your email isn't verified yet. Enter the code from your inbox or resend the email.",
      );
      expect(
        mapAuthError(const AuthException('x', code: 'otp_expired')).message,
        'That code is incorrect or has expired. Check the digits or request a new code.',
      );
      expect(
        mapAuthError(
          const AuthException('x', code: 'over_email_send_rate_limit'),
        ).isRetryable,
        isTrue,
      );
      expect(
        mapAuthError(const AuthException('raw server text')).message,
        'We could not sign you in. Please try again.',
      );
    });

    test('never shows a raw network exception', () {
      final network = mapAuthError(const SocketException('offline'));
      expect(network.code, 'NETWORK');
      expect(network.isRetryable, isTrue);

      final timeout = mapAuthError(TimeoutException('slow'));
      expect(timeout.code, 'NETWORK');

      // supabase_flutter wraps DNS/TLS failures in this AuthException subclass.
      final fetch = mapAuthError(AuthRetryableFetchException(
        message: 'ClientException with SocketException: Failed host lookup',
      ));
      expect(fetch.code, 'NETWORK');
      expect(fetch.isRetryable, isTrue);
      expect(
        fetch.message,
        "Can't reach SmartKabari. Check your internet and retry.",
      );
    });

    test('falls back to a safe unknown failure', () {
      final failure = mapAuthError(StateError('boom'));
      expect(failure.code, 'UNKNOWN');
      expect(failure.message, 'Something went wrong. Please retry.');
      expect(failure.isRetryable, isTrue);
    });
  });
}
