import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/data/supabase/error_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('maps business codes to the spec messages', () {
    expect(
      mapError(const PostgrestException(message: 'BOOKING_ALREADY_TAKEN'))
          .message,
      'Another kabariwala accepted this pickup first.',
    );
    expect(
      mapError(const PostgrestException(message: 'INVALID_STATE')).message,
      'This pickup has already moved on. Refresh to see the latest status.',
    );
    expect(
      mapError(const PostgrestException(message: 'NOT_PARTICIPANT')).message,
      "You don't have access to this pickup.",
    );
    expect(
      mapError(const PostgrestException(message: 'COLLECTOR_NOT_ACTIVE'))
          .message,
      'Your collector account is still pending approval.',
    );
    expect(
      mapError(const PostgrestException(message: 'PRICE_MISSING')).message,
      'A reference price is missing for one material. Try again later.',
    );
    expect(
      mapError(const PostgrestException(message: 'PHONE_INVALID')).message,
      'Enter a valid Pakistani mobile number (03XX XXXXXXX).',
    );
    expect(
      mapError(const PostgrestException(message: 'INVALID_QUANTITY')).message,
      'Check the weights. Each material needs a valid amount.',
    );
    expect(
      mapError(const PostgrestException(message: 'INVALID_SLOT')).message,
      'Choose a pickup date within the next 14 days.',
    );
    expect(
      mapError(const PostgrestException(message: 'INVALID_DATE')).message,
      'Choose a pickup date within the next 14 days.',
    );
    expect(
      mapError(const PostgrestException(message: '23505')).message,
      'That material is already in this pickup.',
    );
    expect(
      mapError(const PostgrestException(
        message: 'duplicate key value violates unique constraint',
        code: '23505',
      )).message,
      'That material is already in this pickup.',
    );
    expect(
      mapError(const PostgrestException(
        message: 'JWT expired',
        code: 'PGRST301',
      )).message,
      'Your session expired. Please sign in again.',
    );
  });

  test('client-visible network and unknown failures match 4.4', () {
    final network = mapError(const SocketException('offline'));
    expect(network.code, 'NETWORK');
    expect(network.isRetryable, isTrue);
    expect(
      network.message,
      "Can't reach SmartKabari. Check your internet and retry.",
    );

    final timeout = mapError(TimeoutException('slow'));
    expect(timeout.code, 'NETWORK');
    expect(timeout.isRetryable, isTrue);

    final failure = mapError(const PostgrestException(message: '22000'));
    expect(failure.code, '22000');
    expect(failure.message, 'Something went wrong. Please retry.');
  });

  test('single() no-row failures keep the non-retryable JSON code', () {
    final failure = mapError(const PostgrestException(
      message: 'JSON object requested, multiple (or no) rows returned',
      code: 'PGRST116',
      details: 'The result contains 0 rows',
    ));
    expect(failure.code, 'JSON');
    expect(failure.isRetryable, isFalse);
    expect(failure.message, 'Something went wrong. Please retry.');
  });
}
