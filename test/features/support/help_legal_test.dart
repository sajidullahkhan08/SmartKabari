import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/app_settings.dart';
import 'package:smartkabari/domain/models/profile.dart';
import 'package:smartkabari/features/support/presentation/help_screen.dart';

import '../../fakes/fake_repositories.dart';

Profile _profile(UserRole role) => Profile(
      id: 'user-1',
      fullName: role == UserRole.collector ? 'Bilal Ahmed' : 'Ayesha Khan',
      phone: '03001234567',
      city: 'Islamabad',
      area: 'G-11',
      role: role,
      accountStatus: AccountStatus.active,
    );

Widget _helpApp(UserRole role) => ProviderScope(
      overrides: [
        authRepositoryProvider
            .overrideWithValue(FakeAuthRepository(userId: 'user-1')),
        profileRepositoryProvider
            .overrideWithValue(FakeProfileRepository(_profile(role))),
        initialSettingsProvider.overrideWithValue(const AppSettings()),
        settingsRepositoryProvider.overrideWithValue(FakeSettingsRepository()),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const HelpScreen(),
      ),
    );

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

  testWidgets('help shows customer FAQs and expands an answer', (tester) async {
    await tester.pumpWidget(_helpApp(UserRole.customer));
    await tester.pumpAndSettle();

    expect(find.text('Help & FAQ'), findsOneWidget);
    expect(find.text('Showing answers for customers.'), findsOneWidget);
    expect(find.text('How are prices decided?'), findsOneWidget);
    expect(find.text('Who can see open pickups?'), findsNothing);

    await tester.tap(find.text('How are prices decided?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('reference rate per kg'), findsOneWidget);

    expect(find.text('Privacy policy'), findsOneWidget);
    expect(find.text('Terms of use'), findsOneWidget);
  });

  testWidgets('help shows kabariwala FAQs for collectors', (tester) async {
    await tester.pumpWidget(_helpApp(UserRole.collector));
    await tester.pumpAndSettle();

    expect(find.text('Showing answers for kabariwalas.'), findsOneWidget);
    expect(find.text('Who can see open pickups?'), findsOneWidget);
    expect(find.text('How are prices decided?'), findsNothing);
  });

  testWidgets('privacy policy renders its sections under a plain navigator',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const LegalScreen(kind: LegalKind.privacy),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Privacy policy'), findsOneWidget);
    expect(find.text('What we collect'), findsOneWidget);
    expect(find.text('How we use it'), findsOneWidget);
    expect(find.text('Go to help & support'), findsOneWidget);
  });

  testWidgets('terms of use renders its sections under a plain navigator',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const LegalScreen(kind: LegalKind.terms),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Terms of use'), findsOneWidget);
    expect(find.text('Using SmartKabari'), findsOneWidget);
    expect(find.text('Cash payment'), findsOneWidget);
  });
}
