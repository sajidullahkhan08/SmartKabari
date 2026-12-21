import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/admin_models.dart';
import 'package:smartkabari/domain/models/profile.dart';
import 'package:smartkabari/features/admin/presentation/admin_review_screen.dart';

import '../../fakes/fake_repositories.dart';

const _profile = Profile(
  id: 'admin-1',
  fullName: 'Sajidullah Khan',
  phone: '03001234567',
  city: 'Islamabad',
  area: 'G-11',
  role: UserRole.customer,
  accountStatus: AccountStatus.active,
);

AdminCollector _collector(AccountStatus status) => AdminCollector(
      id: 'collector-1',
      fullName: 'Bilal Ahmed',
      email: 'bilal@example.com',
      phone: '03009876543',
      city: 'Islamabad',
      area: 'G-10',
      accountStatus: status,
      emailVerified: true,
      createdAt: DateTime(2026, 12, 20),
    );

void main() {
  testWidgets('non-admin sees only the restricted state and no queue',
      (tester) async {
    final auth = FakeAuthRepository(userId: 'user-1');
    final admin = FakeAdminRepository(
      isAdminValue: false,
      collectors: [_collector(AccountStatus.pending)],
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        adminRepositoryProvider.overrideWithValue(admin),
        profileRepositoryProvider.overrideWithValue(
          FakeProfileRepository(_profile),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const AdminReviewScreen(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Admins only'), findsOneWidget);
    expect(find.text('Kabariwala review'), findsNothing);
    expect(find.text('Bilal Ahmed'), findsNothing);
    expect(admin.calls, ['isAdmin']);
  });

  testWidgets('admin sees pending queue and approve requires a reason',
      (tester) async {
    final auth = FakeAuthRepository(userId: 'admin-1');
    final admin = FakeAdminRepository(
      isAdminValue: true,
      collectors: [_collector(AccountStatus.pending)],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          adminRepositoryProvider.overrideWithValue(admin),
          profileRepositoryProvider
              .overrideWithValue(FakeProfileRepository(_profile)),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AdminReviewScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kabariwala review'), findsOneWidget);
    expect(find.text('Bilal Ahmed'), findsOneWidget);
    expect(find.text('Email verified'), findsOneWidget);
    expect(admin.calls, contains('listCollectors:pending'));

    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expect(find.text('Approve Bilal Ahmed?'), findsOneWidget);

    // Empty reason is rejected inside the dialog.
    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Approve'),
    ));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a reason between 3 and 300 characters.'),
      findsOneWidget,
    );
    expect(
      admin.calls.where((c) => c.startsWith('reviewCollector')),
      isEmpty,
    );

    await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'CNIC-free profile and area checked');
    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Approve'),
    ));
    await tester.pumpAndSettle();

    expect(
      admin.calls,
      contains(
          'reviewCollector:collector-1:approve:CNIC-free profile and area checked'),
    );
    // Queue is reloaded after the review and an audit entry is recorded.
    expect(
      admin.calls.where((c) => c == 'listCollectors:pending').length,
      greaterThan(1),
    );
  });

  testWidgets('audit tab loads and renders admin review history',
      (tester) async {
    final auth = FakeAuthRepository(userId: 'admin-1');
    final admin = FakeAdminRepository(
      isAdminValue: true,
      audit: [
        AdminAuditEntry(
          id: 1,
          adminId: 'admin-1',
          adminName: 'Sajidullah Khan',
          targetUserId: 'collector-1',
          targetName: 'Bilal Ahmed',
          action: AdminReviewAction.approve,
          oldStatus: AccountStatus.pending,
          newStatus: AccountStatus.active,
          reason: 'Details checked',
          createdAt: DateTime(2026, 12, 21, 10, 30),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          adminRepositoryProvider.overrideWithValue(admin),
          profileRepositoryProvider
              .overrideWithValue(FakeProfileRepository(_profile)),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AdminReviewScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Audit log'));
    await tester.pumpAndSettle();

    expect(admin.calls, contains('fetchAuditLog'));
    expect(find.text('Approve: Bilal Ahmed'), findsOneWidget);
    expect(find.text('Details checked'), findsOneWidget);
    expect(find.textContaining('Sajidullah Khan'), findsOneWidget);
  });

  testWidgets('suspended tab offers Reactivate and sends the chosen action',
      (tester) async {
    final auth = FakeAuthRepository(userId: 'admin-1');
    final admin = FakeAdminRepository(
      isAdminValue: true,
      collectors: [_collector(AccountStatus.suspended)],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          adminRepositoryProvider.overrideWithValue(admin),
          profileRepositoryProvider
              .overrideWithValue(FakeProfileRepository(_profile)),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AdminReviewScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Suspended'));
    await tester.pumpAndSettle();
    expect(admin.calls, contains('listCollectors:suspended'));
    expect(find.text('Reactivate'), findsOneWidget);

    await tester.tap(find.text('Reactivate'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'Appeal accepted');
    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Reactivate'),
    ));
    await tester.pumpAndSettle();

    expect(
      admin.calls,
      contains('reviewCollector:collector-1:reactivate:Appeal accepted'),
    );
  });
}
