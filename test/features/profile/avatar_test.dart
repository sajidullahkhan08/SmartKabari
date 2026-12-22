import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/router/routes.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/core/widgets/widgets.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/app_settings.dart';
import 'package:smartkabari/domain/models/profile.dart';
import 'package:smartkabari/features/profile/application/avatar_controller.dart';
import 'package:smartkabari/features/profile/presentation/profile_screen.dart';

import '../../fakes/fake_repositories.dart';

const _profile = Profile(
  id: 'user-1',
  fullName: 'Ayesha Khan',
  phone: '03001234567',
  city: 'Islamabad',
  area: 'G-11',
  role: UserRole.customer,
  accountStatus: AccountStatus.active,
);

final _withAvatar = _profile.copyWith(
  avatarPath: 'user-1/avatar-0.jpg',
  avatarUpdatedAt: DateTime(2026, 12, 1),
);

final _jpegBytes = Uint8List.fromList(List<int>.filled(64, 7));

GoRouter _router() => GoRouter(
      initialLocation: AppRoutes.customerProfile,
      routes: [
        GoRoute(
          path: AppRoutes.customerProfile,
          builder: (_, __) => const ProfileScreen(),
        ),
      ],
    );

Widget _app({
  required FakeProfileRepository profiles,
  AvatarBytesPicker? picker,
}) =>
    ProviderScope(
      overrides: [
        authRepositoryProvider
            .overrideWithValue(FakeAuthRepository(userId: 'user-1')),
        adminRepositoryProvider.overrideWithValue(FakeAdminRepository()),
        profileRepositoryProvider.overrideWithValue(profiles),
        collectorRepositoryProvider
            .overrideWithValue(FakeCollectorRepository()),
        notificationRepositoryProvider
            .overrideWithValue(FakeNotificationRepository()),
        savedAddressRepositoryProvider
            .overrideWithValue(FakeSavedAddressRepository()),
        supportRepositoryProvider.overrideWithValue(FakeSupportRepository()),
        settingsRepositoryProvider.overrideWithValue(FakeSettingsRepository()),
        initialSettingsProvider.overrideWithValue(AppSettings.fallback),
        if (picker != null) avatarPickerProvider.overrideWithValue(picker),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: _router(),
      ),
    );

void _setView(Size size) {
  final view = TestWidgetsFlutterBinding.ensureInitialized()
      .platformDispatcher
      .views
      .first;
  view.physicalSize = size;
  view.devicePixelRatio = 1;
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byType(ProfileAvatar));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => _setView(const Size(1080, 2400)));

  tearDown(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  test('Profile parses and copies avatar fields', () {
    final profile = Profile.fromMap({
      'id': 'user-1',
      'full_name': 'Ayesha Khan',
      'phone': '03001234567',
      'city': 'Islamabad',
      'area': 'G-11',
      'role': 'customer',
      'account_status': 'active',
      'avatar_path': 'user-1/avatar-5.jpg',
      'avatar_updated_at': '2026-12-01T10:30:00Z',
    });
    expect(profile.avatarPath, 'user-1/avatar-5.jpg');
    expect(profile.avatarUpdatedAt, DateTime.utc(2026, 12, 1, 10, 30));

    final cleared = profile.copyWith(avatarPath: null, avatarUpdatedAt: null);
    expect(cleared.avatarPath, isNull);
    expect(cleared.avatarUpdatedAt, isNull);

    final renamed = profile.copyWith(fullName: 'Ayesha Raza');
    expect(renamed.fullName, 'Ayesha Raza');
    expect(renamed.avatarPath, 'user-1/avatar-5.jpg');

    final legacy = Profile.fromMap({
      'id': 'user-2',
      'full_name': 'Bilal Ahmed',
      'phone': '03009876543',
      'city': 'Islamabad',
      'role': 'collector',
      'account_status': 'pending',
    });
    expect(legacy.avatarPath, isNull);
    expect(legacy.avatarUpdatedAt, isNull);
  });

  test('initialsFor uses first and last words or two letters', () {
    expect(initialsFor('Sajidullah Khan'), 'SK');
    expect(initialsFor('Ali Khan'), 'AK');
    expect(initialsFor('Ali'), 'AL');
    expect(initialsFor('  '), '?');
  });

  testWidgets('ProfileAvatar shows initials when there is no URL',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ProfileAvatar(initials: initialsFor('Sajidullah Khan')),
          ),
        ),
      ),
    );
    expect(find.text('SK'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('tapping the avatar opens the photo sheet without Remove',
      (tester) async {
    await tester.pumpWidget(
      _app(profiles: FakeProfileRepository(_profile)),
    );
    await tester.pumpAndSettle();

    expect(find.text('AK'), findsOneWidget);
    await _openSheet(tester);

    expect(find.text('Profile photo'), findsOneWidget);
    expect(find.text('Take photo'), findsOneWidget);
    expect(find.text('Choose from gallery'), findsOneWidget);
    expect(find.text('Remove photo'), findsNothing);
    expect(find.text('Cancel'), findsOneWidget);
  });

  testWidgets('picking from the gallery uploads and saves the photo',
      (tester) async {
    final profiles = FakeProfileRepository(_profile);
    await tester.pumpWidget(_app(
      profiles: profiles,
      picker: (_) async => _jpegBytes,
    ));
    await tester.pumpAndSettle();

    await _openSheet(tester);
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();

    expect(profiles.calls, contains('uploadAvatar'));
    expect(profiles.profile?.avatarPath, 'user-1/avatar-1.jpg');
    expect(find.text('Profile photo updated.'), findsOneWidget);
  });

  testWidgets('cancelling the picker makes no upload call', (tester) async {
    final profiles = FakeProfileRepository(_profile);
    await tester.pumpWidget(_app(
      profiles: profiles,
      picker: (_) async => null,
    ));
    await tester.pumpAndSettle();

    await _openSheet(tester);
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();

    expect(profiles.calls, isNot(contains('uploadAvatar')));
    expect(find.text('Profile photo updated.'), findsNothing);
  });

  testWidgets('upload failure shows the mapped error banner', (tester) async {
    final profiles = FakeProfileRepository(_profile)
      ..avatarFailure = const AppFailure(
        code: 'STORAGE',
        message: 'Could not upload your photo. Please try again.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(
      profiles: profiles,
      picker: (_) async => _jpegBytes,
    ));
    await tester.pumpAndSettle();

    await _openSheet(tester);
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not upload your photo. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('AK'), findsOneWidget);
    expect(profiles.profile?.avatarPath, isNull);
  });

  testWidgets('a denied picker shows the friendly permission banner',
      (tester) async {
    final profiles = FakeProfileRepository(_profile);
    await tester.pumpWidget(_app(
      profiles: profiles,
      picker: (_) async => throw PlatformException(code: 'photo_access_denied'),
    ));
    await tester.pumpAndSettle();

    await _openSheet(tester);
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Allow photo access in system settings to change your picture.',
      ),
      findsOneWidget,
    );
    expect(profiles.calls, isNot(contains('uploadAvatar')));
  });

  testWidgets('an oversized image is rejected before uploading',
      (tester) async {
    final profiles = FakeProfileRepository(_profile);
    final big = Uint8List(maxAvatarBytes + 1);
    await tester.pumpWidget(_app(
      profiles: profiles,
      picker: (_) async => big,
    ));
    await tester.pumpAndSettle();

    await _openSheet(tester);
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();

    expect(
      find.text('Image is too large. Choose a photo under 2 MB.'),
      findsOneWidget,
    );
    expect(profiles.calls, isNot(contains('uploadAvatar')));
  });

  testWidgets('removing an existing photo confirms then clears it',
      (tester) async {
    final profiles = FakeProfileRepository(_withAvatar);
    await tester.pumpWidget(_app(
      profiles: profiles,
      picker: (_) async => null,
    ));
    await tester.pumpAndSettle();

    await _openSheet(tester);
    expect(find.text('Remove photo'), findsOneWidget);
    await tester.tap(find.text('Remove photo'));
    await tester.pumpAndSettle();

    expect(find.text('Remove photo?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(profiles.calls, isNot(contains('removeAvatar')));

    await _openSheet(tester);
    await tester.tap(find.text('Remove photo'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Remove photo'),
      ),
    );
    await tester.pumpAndSettle();

    expect(profiles.calls, contains('removeAvatar'));
    expect(profiles.profile?.avatarPath, isNull);
    expect(find.text('Profile photo removed.'), findsOneWidget);
    expect(find.text('AK'), findsOneWidget);
  });
}
