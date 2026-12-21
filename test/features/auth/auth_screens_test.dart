import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/profile.dart';
import 'package:smartkabari/features/auth/presentation/auth_widgets.dart';
import 'package:smartkabari/features/auth/presentation/pending_approval_screen.dart';
import 'package:smartkabari/features/auth/presentation/verify_email_screen.dart';

import '../../fakes/fake_repositories.dart';

const _pendingCollector = Profile(
  id: 'collector-1',
  fullName: 'Bilal Ahmed',
  phone: '03009876543',
  city: 'Islamabad',
  area: 'G-10',
  role: UserRole.collector,
  accountStatus: AccountStatus.pending,
);

const _activeCollector = Profile(
  id: 'collector-1',
  fullName: 'Bilal Ahmed',
  phone: '03009876543',
  city: 'Islamabad',
  area: 'G-10',
  role: UserRole.collector,
  accountStatus: AccountStatus.active,
);

Widget _wrap(Widget child, List<Override> overrides) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(theme: AppTheme.light, home: child),
    );

void main() {
  group('ResendCodeButton', () {
    testWidgets('enforces cooldown and re-enables after it elapses',
        (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: ResendCodeButton(
              cooldown: const Duration(seconds: 2),
              startCoolingDown: false,
              onResend: () async {
                calls += 1;
                return null;
              },
            ),
          ),
        ),
      );

      expect(find.text('Resend code'), findsOneWidget);
      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump();
      expect(calls, 1);
      expect(find.text('Resend code in 2s'), findsOneWidget);

      // Tapping during cooldown does nothing.
      await tester.tap(find.text('Resend code in 2s'), warnIfMissed: false);
      await tester.pump();
      expect(calls, 1);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Resend code in 1s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Resend code'), findsOneWidget);

      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump();
      expect(calls, 2);
    });

    testWidgets('a failed resend keeps the button available and shows error',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: ResendCodeButton(
              startCoolingDown: false,
              onResend: () async => const AppFailure(
                code: 'over_email_send_rate_limit',
                message: 'Too many attempts. Wait a minute, then try again.',
                isRetryable: true,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump();
      expect(
        find.text('Too many attempts. Wait a minute, then try again.'),
        findsOneWidget,
      );
      expect(find.text('Resend code'), findsOneWidget);
    });
  });

  group('VerifyEmailScreen', () {
    testWidgets('shows check-inbox state and verifies the 6-digit code',
        (tester) async {
      final auth = FakeAuthRepository(email: 'new@example.com');
      await tester.pumpWidget(
        _wrap(
          const VerifyEmailScreen(email: 'new@example.com'),
          [
            authRepositoryProvider.overrideWithValue(auth),
            profileRepositoryProvider
                .overrideWithValue(FakeProfileRepository(_activeCollector)),
          ],
        ),
      );
      await tester.pump();

      expect(find.text('Check your inbox'), findsOneWidget);
      expect(
        find.text('We sent a 6-digit verification code to new@example.com.'),
        findsOneWidget,
      );
      expect(find.textContaining('Resend code in'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '123456');
      await tester.tap(find.text('Verify email'));
      await tester.pump();
      await tester.pump();

      expect(auth.calls, contains('verifySignupOtp:new@example.com:123456'));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('rejects a short code before calling Supabase', (tester) async {
      final auth = FakeAuthRepository(email: 'new@example.com');
      await tester.pumpWidget(
        _wrap(
          const VerifyEmailScreen(email: 'new@example.com'),
          [
            authRepositoryProvider.overrideWithValue(auth),
            profileRepositoryProvider
                .overrideWithValue(FakeProfileRepository(_activeCollector)),
          ],
        ),
      );
      await tester.pump();

      await tester.enterText(find.byType(TextField), '123');
      await tester.tap(find.text('Verify email'));
      await tester.pump();

      expect(
        find.text('Enter the 6-digit code from your email.'),
        findsOneWidget,
      );
      expect(auth.calls, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('shows the mapped failure from a wrong or expired code',
        (tester) async {
      final auth = FakeAuthRepository(email: 'new@example.com')
        ..failure = const AppFailure(
          code: 'otp_expired',
          message:
              'That code is incorrect or has expired. Check the digits or request a new code.',
          isRetryable: false,
        );
      await tester.pumpWidget(
        _wrap(
          const VerifyEmailScreen(email: 'new@example.com'),
          [
            authRepositoryProvider.overrideWithValue(auth),
            profileRepositoryProvider
                .overrideWithValue(FakeProfileRepository(_activeCollector)),
          ],
        ),
      );
      await tester.pump();

      await tester.enterText(find.byType(TextField), '000000');
      await tester.tap(find.text('Verify email'));
      await tester.pump();
      await tester.pump();

      expect(
        find.text(
          'That code is incorrect or has expired. Check the digits or request a new code.',
        ),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('PendingApprovalScreen', () {
    testWidgets(
      'shows verified banner and review step, refreshes, and auto-detects approval',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1080, 2400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final auth = FakeAuthRepository(
          userId: 'collector-1',
          email: 'bilal@example.com',
        );
        final profiles = FakeProfileRepository(_pendingCollector);
        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            profileRepositoryProvider.overrideWithValue(profiles),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const PendingApprovalScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Email verified'), findsWidgets);
        expect(find.text('Kabariwala approval'), findsOneWidget);
        expect(find.text('bilal@example.com'), findsOneWidget);
        expect(find.text('Refresh status'), findsOneWidget);

        final before = profiles.calls.length;
        await tester.tap(find.text('Refresh status'));
        await tester.pumpAndSettle();
        expect(profiles.calls.length, greaterThan(before));

        // Simulate a Realtime profile update from the admin RPC.
        profiles.pushProfile(_activeCollector);
        await tester.pumpAndSettle();
        expect(
          container.read(authControllerProvider).valueOrNull?.accountStatus,
          AccountStatus.active,
        );
      },
    );

    testWidgets('refreshes when the app resumes', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1080, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final auth = FakeAuthRepository(
        userId: 'collector-1',
        email: 'bilal@example.com',
      );
      final profiles = FakeProfileRepository(_pendingCollector);
      await tester.pumpWidget(
        _wrap(
          const PendingApprovalScreen(),
          [
            authRepositoryProvider.overrideWithValue(auth),
            profileRepositoryProvider.overrideWithValue(profiles),
          ],
        ),
      );
      await tester.pumpAndSettle();
      final before = profiles.calls.where((c) => c == 'fetchMyProfile').length;

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(
        profiles.calls.where((c) => c == 'fetchMyProfile').length,
        greaterThan(before),
      );
    });
  });
}
