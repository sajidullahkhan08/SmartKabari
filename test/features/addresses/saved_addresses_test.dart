import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/core/widgets/widgets.dart';
import 'package:smartkabari/domain/models/app_settings.dart';
import 'package:smartkabari/domain/models/saved_address.dart';
import 'package:smartkabari/features/addresses/presentation/saved_addresses_screen.dart';

import '../../fakes/fake_repositories.dart';

const _home = SavedAddress(
  id: 'a1',
  label: 'Home',
  addressLine: 'House 12, Street 4, G-11/3',
  area: 'G-11',
  city: 'Islamabad',
);

Widget _app(FakeSavedAddressRepository repo) => ProviderScope(
      overrides: [
        savedAddressRepositoryProvider.overrideWithValue(repo),
        initialSettingsProvider.overrideWithValue(const AppSettings()),
        settingsRepositoryProvider.overrideWithValue(FakeSettingsRepository()),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const SavedAddressesScreen(),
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

Future<void> _fillAddress(
  WidgetTester tester, {
  required String label,
  required String line,
  required String area,
}) async {
  await tester.enterText(find.byType(TextField).at(0), label);
  await tester.enterText(find.byType(TextField).at(1), line);
  await tester.ensureVisible(find.byType(AppDropdownField));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(AppDropdownField));
  await tester.pumpAndSettle();
  final sheet = find.byType(AreaPickerSheet);
  await tester.enterText(
    find.descendant(of: sheet, matching: find.byType(TextField)),
    area,
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find
        .descendant(of: sheet, matching: find.widgetWithText(ListTile, area))
        .first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('empty list shows the empty state with an add action',
      (tester) async {
    _useLargeSurface(tester);
    await tester.pumpWidget(_app(FakeSavedAddressRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Saved addresses'), findsOneWidget);
    expect(find.text('No saved addresses'), findsOneWidget);
    expect(
      find.text(
        'Save your home or shop address once and reuse it when booking a pickup.',
      ),
      findsOneWidget,
    );
    expect(find.byType(SecondaryButton), findsOneWidget);
  });

  testWidgets('empty save form shows the three field errors and does not save',
      (tester) async {
    _useLargeSurface(tester);
    final repo = FakeSavedAddressRepository();
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add address'));
    await tester.pumpAndSettle();
    expect(find.text('Save address'), findsOneWidget);

    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a short label (1-40 characters).'), findsOneWidget);
    expect(
      find.text('Enter the street address and house or shop number.'),
      findsOneWidget,
    );
    expect(find.text('Choose your area.'), findsOneWidget);
    expect(repo.calls.where((c) => c.startsWith('saveAddress')), isEmpty);
    expect(find.text('Save address'), findsOneWidget);
  });

  testWidgets('adding an address saves it and shows the snack and row',
      (tester) async {
    _useLargeSurface(tester);
    final repo = FakeSavedAddressRepository();
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add address'));
    await tester.pumpAndSettle();
    await _fillAddress(
      tester,
      label: 'Home',
      line: 'House 12, Street 4, G-11/3',
      area: 'G-11',
    );
    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();

    expect(repo.calls, contains('saveAddress:new:Home:G-11'));
    expect(find.text('Address saved.'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('House 12, Street 4, G-11/3'), findsOneWidget);
    expect(find.text('G-11 · Islamabad'), findsOneWidget);
  });

  testWidgets('label is capped at 40 characters before saving', (tester) async {
    _useLargeSurface(tester);
    final repo = FakeSavedAddressRepository();
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add address'));
    await tester.pumpAndSettle();
    const longLabel = 'A very long address label that goes past the limit';
    await _fillAddress(
      tester,
      label: longLabel,
      line: 'House 12, Street 4, G-11/3',
      area: 'G-11',
    );
    final labelField = tester.widget<TextField>(find.byType(TextField).at(0));
    final capped = longLabel.substring(0, 40);
    expect(labelField.controller?.text, capped);

    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a short label (1-40 characters).'), findsNothing);
    expect(repo.calls, contains('saveAddress:new:$capped:G-11'));
    expect(find.text(capped), findsOneWidget);
    expect(find.text(longLabel), findsNothing);
  });

  testWidgets('editing prefills the sheet and updates the row', (tester) async {
    _useLargeSurface(tester);
    final repo = FakeSavedAddressRepository(addresses: const [_home]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit Home'));
    await tester.pumpAndSettle();
    expect(find.text('Edit address'), findsOneWidget);
    expect(find.text('Update address'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Shop');
    await tester.tap(find.text('Update address'));
    await tester.pumpAndSettle();

    expect(repo.calls, contains('saveAddress:a1:Shop:G-11'));
    expect(find.text('Address updated.'), findsOneWidget);
    expect(find.text('Shop'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
  });

  testWidgets('deleting asks for confirmation and removes the row',
      (tester) async {
    _useLargeSurface(tester);
    final repo = FakeSavedAddressRepository(addresses: const [_home]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Delete Home'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this address?'), findsOneWidget);
    expect(
      find.text('Saved address "Home" will be removed.'),
      findsOneWidget,
    );

    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Delete'),
    ));
    await tester.pumpAndSettle();

    expect(repo.calls, contains('deleteAddress:a1'));
    expect(find.text('Address deleted.'), findsOneWidget);
    expect(find.text('No saved addresses'), findsOneWidget);
  });

  testWidgets('cancelling the delete dialog keeps the address', (tester) async {
    _useLargeSurface(tester);
    final repo = FakeSavedAddressRepository(addresses: const [_home]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Delete Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(repo.calls.where((c) => c.startsWith('deleteAddress')), isEmpty);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('delete failure shows the mapped message and keeps the row',
      (tester) async {
    _useLargeSurface(tester);
    final repo = FakeSavedAddressRepository(addresses: const [_home])
      ..deleteFailure = const AppFailure(
        code: 'NETWORK',
        message: 'Check your connection and try again.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Delete Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Delete'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Check your connection and try again.'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('save failure shows the mapped error inside the sheet',
      (tester) async {
    _useLargeSurface(tester);
    final repo = FakeSavedAddressRepository()
      ..saveFailure = const AppFailure(
        code: 'LIMIT',
        message: 'You can save up to 10 addresses.',
        isRetryable: false,
      );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add address'));
    await tester.pumpAndSettle();
    await _fillAddress(
      tester,
      label: 'Home',
      line: 'House 12, Street 4, G-11/3',
      area: 'G-11',
    );
    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();

    expect(find.text('You can save up to 10 addresses.'), findsOneWidget);
    expect(find.text('Save address'), findsOneWidget);
    expect(find.text('Address saved.'), findsNothing);
  });

  testWidgets('ten saved addresses hides the list add button', (tester) async {
    _useLargeSurface(tester);
    final repo = FakeSavedAddressRepository(addresses: [
      for (var i = 0; i < 10; i++)
        SavedAddress(
          id: 'a$i',
          label: 'Address $i',
          addressLine: 'House $i, Street $i, G-11/$i',
          area: 'G-11',
          city: 'Islamabad',
        ),
    ]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(SecondaryButton, 'Add address'),
      findsNothing,
    );
    expect(find.byTooltip('Add address'), findsOneWidget);
  });

  testWidgets('load error can be retried', (tester) async {
    _useLargeSurface(tester);
    final repo = FakeSavedAddressRepository(addresses: const [_home])
      ..failure = const AppFailure(
        code: 'NETWORK',
        message: 'Check your connection and try again.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('Check your connection and try again.'), findsOneWidget);

    repo.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('saved addresses fit at 200% text scale', (tester) async {
    _useLargeSurface(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      _app(FakeSavedAddressRepository(addresses: const [_home])),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Home'), findsOneWidget);
  });
}
