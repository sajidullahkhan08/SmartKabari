import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/app_settings.dart';
import 'package:smartkabari/domain/models/profile.dart';
import 'package:smartkabari/domain/models/support_request.dart';
import 'package:smartkabari/features/support/presentation/support_screen.dart';

import '../../fakes/fake_repositories.dart';

const _customer = Profile(
  id: 'user-1',
  fullName: 'Ayesha Khan',
  phone: '03001234567',
  city: 'Islamabad',
  area: 'G-11',
  role: UserRole.customer,
  accountStatus: AccountStatus.active,
);

Profile _deletionPending() => Profile(
      id: _customer.id,
      fullName: _customer.fullName,
      phone: _customer.phone,
      city: _customer.city,
      area: _customer.area,
      role: _customer.role,
      accountStatus: _customer.accountStatus,
      deletionRequestedAt: DateTime(2026, 12, 21, 10),
    );

Widget _app({
  required FakeSupportRepository support,
  FakeProfileRepository? profiles,
}) =>
    ProviderScope(
      overrides: [
        authRepositoryProvider
            .overrideWithValue(FakeAuthRepository(userId: 'user-1')),
        profileRepositoryProvider
            .overrideWithValue(profiles ?? FakeProfileRepository(_customer)),
        supportRepositoryProvider.overrideWithValue(support),
        initialSettingsProvider.overrideWithValue(const AppSettings()),
        settingsRepositoryProvider.overrideWithValue(FakeSettingsRepository()),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const SupportScreen(),
      ),
    );

void _useLargeSurface(WidgetTester tester) {
  final view = TestWidgetsFlutterBinding.ensureInitialized()
      .platformDispatcher
      .views
      .first;
  view.physicalSize = const Size(1080, 2400);
  view.devicePixelRatio = 1;
  addTearDown(() {
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.physicalSize = const Size(1080, 2400);
    view.devicePixelRatio = 1;
  });

  tearDown(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  testWidgets('renders the form, empty history and deletion section',
      (tester) async {
    _useLargeSurface(tester);
    await tester.pumpWidget(_app(support: FakeSupportRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Help & support'), findsOneWidget);
    expect(find.text('Send a message'), findsOneWidget);
    for (final label in [
      'Account',
      'Pickup',
      'Payment',
      'App problem',
      'Other',
    ]) {
      expect(find.widgetWithText(ChoiceChip, label), findsOneWidget);
    }
    expect(find.text('Send to support'), findsOneWidget);
    expect(find.text('Your requests'), findsOneWidget);
    expect(
      find.text('No requests yet. Messages you send appear here.'),
      findsOneWidget,
    );
    expect(find.text('Delete account'), findsOneWidget);
    expect(find.text('Request account deletion'), findsOneWidget);
  });

  testWidgets('empty submit shows both validation errors without calling RPC',
      (tester) async {
    _useLargeSurface(tester);
    final support = FakeSupportRepository();
    await tester.pumpWidget(_app(support: support));
    await tester.pumpAndSettle();

    await _tapVisible(tester, find.text('Send to support'));

    expect(
      find.text('Enter a subject between 3 and 120 characters.'),
      findsOneWidget,
    );
    expect(
      find.text('Describe the issue in 10 to 1000 characters.'),
      findsOneWidget,
    );
    expect(
      support.calls.where((c) => c.startsWith('createRequest')),
      isEmpty,
    );
  });

  testWidgets('sending a request calls the repository and refreshes history',
      (tester) async {
    _useLargeSurface(tester);
    final support = FakeSupportRepository();
    await tester.pumpWidget(_app(support: support));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Payment'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Slip payment wrong');
    await tester.enterText(
      find.byType(TextField).at(1),
      'The recorded weight on my slip looks wrong.',
    );
    await _tapVisible(tester, find.text('Send to support'));

    expect(
      support.calls,
      contains('createRequest:payment:Slip payment wrong'),
    );
    expect(
      find.text('Support request sent. We will reply in Activity.'),
      findsOneWidget,
    );
    expect(find.text('Slip payment wrong'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(
      find.text('No requests yet. Messages you send appear here.'),
      findsNothing,
    );
  });

  testWidgets('create failure shows the mapped message and keeps the form',
      (tester) async {
    _useLargeSurface(tester);
    final support = FakeSupportRepository()
      ..createFailure = const AppFailure(
        code: 'RATE_LIMIT',
        message: 'Please wait a minute before sending another message.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(support: support));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Pickup problem');
    await tester.enterText(
      find.byType(TextField).at(1),
      'Nobody arrived in the pickup window.',
    );
    await _tapVisible(tester, find.text('Send to support'));

    expect(
      find.text('Please wait a minute before sending another message.'),
      findsOneWidget,
    );
    expect(find.text('Pickup problem'), findsOneWidget);
  });

  testWidgets('history shows status and admin reply', (tester) async {
    _useLargeSurface(tester);
    final support = FakeSupportRepository(requests: [
      SupportRequest(
        id: 'sr-1',
        category: 'payment',
        subject: 'Weight looks wrong',
        message: 'The slip shows 4 kg but my scale said 5 kg.',
        status: 'resolved',
        adminNote: 'We checked the weights and corrected the slip.',
        createdAt: DateTime(2026, 12, 20, 9),
      ),
      SupportRequest(
        id: 'sr-2',
        category: 'bug',
        subject: 'App closed',
        message: 'The app closed while I was uploading a photo.',
        status: 'in_review',
        createdAt: DateTime(2026, 12, 21, 9),
      ),
    ]);
    await tester.pumpWidget(_app(support: support));
    await tester.pumpAndSettle();

    expect(find.text('Weight looks wrong'), findsOneWidget);
    expect(find.text('Resolved'), findsOneWidget);
    expect(find.text('Reply from support'), findsOneWidget);
    expect(
      find.text('We checked the weights and corrected the slip.'),
      findsOneWidget,
    );
    expect(find.text('App closed'), findsOneWidget);
    expect(find.text('In review'), findsOneWidget);
  });

  testWidgets('support status labels map the known wires', (tester) async {
    expect(supportStatusLabel('open'), 'Open');
    expect(supportStatusLabel('in_review'), 'In review');
    expect(supportStatusLabel('resolved'), 'Resolved');
    expect(supportStatusLabel('other'), 'other');
  });

  testWidgets('history load error can be retried', (tester) async {
    _useLargeSurface(tester);
    final support = FakeSupportRepository()
      ..failure = const AppFailure(
        code: 'NETWORK',
        message: 'Check your connection and try again.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(support: support));
    await tester.pumpAndSettle();

    expect(
      find.text('We could not load your support requests.'),
      findsOneWidget,
    );

    support.failure = null;
    await _tapVisible(tester, find.text('Retry'));

    expect(
      find.text('No requests yet. Messages you send appear here.'),
      findsOneWidget,
    );
  });

  testWidgets('deletion request validates, submits and flips the banner',
      (tester) async {
    _useLargeSurface(tester);
    final profiles = FakeProfileRepository(_customer);
    final support = FakeSupportRepository(
      onDeletionRequested: (_) => profiles.profile = _deletionPending(),
    );
    await tester.pumpWidget(_app(support: support, profiles: profiles));
    await tester.pumpAndSettle();

    await _tapVisible(tester, find.text('Request account deletion'));
    expect(find.text('Send deletion request'), findsOneWidget);

    await _tapVisible(tester, find.text('Send deletion request'));
    expect(find.text('Tell us the reason in 10 to 1000 characters.'),
        findsOneWidget);
    expect(
      support.calls.where((c) => c.startsWith('requestAccountDeletion')),
      isEmpty,
    );

    await tester.enterText(
      find.byType(TextField).last,
      'I no longer need this account.',
    );
    await _tapVisible(tester, find.text('Send deletion request'));

    expect(
      support.calls,
      contains('requestAccountDeletion:I no longer need this account.'),
    );
    expect(
      find.text('Account deletion requested. Support will review it.'),
      findsOneWidget,
    );
    expect(find.text('Deletion requested'), findsOneWidget);
    expect(find.text('Cancel deletion request'), findsOneWidget);
    expect(find.text('Request account deletion'), findsNothing);
  });

  testWidgets('pending deletion can be cancelled after confirmation',
      (tester) async {
    _useLargeSurface(tester);
    final profiles = FakeProfileRepository(_deletionPending());
    final support = FakeSupportRepository(
      onDeletionCancelled: () => profiles.profile = _customer,
    );
    await tester.pumpWidget(_app(support: support, profiles: profiles));
    await tester.pumpAndSettle();

    expect(find.text('Deletion requested'), findsOneWidget);
    await _tapVisible(tester, find.text('Cancel deletion request'));
    expect(find.text('Keep your account?'), findsOneWidget);
    expect(
      find.text('Your pending deletion request will be cancelled.'),
      findsOneWidget,
    );

    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Keep account'),
    ));
    await tester.pumpAndSettle();

    expect(support.calls, contains('cancelAccountDeletion'));
    expect(find.text('Deletion request cancelled.'), findsOneWidget);
    expect(find.text('Deletion requested'), findsNothing);
    expect(find.text('Request account deletion'), findsOneWidget);
  });

  testWidgets('deletion failure shows the mapped message', (tester) async {
    _useLargeSurface(tester);
    final support = FakeSupportRepository()
      ..deletionFailure = const AppFailure(
        code: 'NETWORK',
        message: 'Check your connection and try again.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(support: support));
    await tester.pumpAndSettle();

    await _tapVisible(tester, find.text('Request account deletion'));
    await tester.enterText(
      find.byType(TextField).last,
      'I no longer need this account.',
    );
    await _tapVisible(tester, find.text('Send deletion request'));

    expect(find.text('Check your connection and try again.'), findsOneWidget);
    expect(find.text('Deletion requested'), findsNothing);
  });

  testWidgets('support screen fits at 200% text scale', (tester) async {
    _useLargeSurface(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(_app(support: FakeSupportRepository()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Send to support'), findsOneWidget);
  });
}
