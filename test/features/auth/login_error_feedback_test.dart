import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/app.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/widgets/widgets.dart';

import '../../fakes/fake_repositories.dart';

void main() {
  testWidgets('failed sign-in keeps the form and shows the mapped error',
      (tester) async {
    final auth = FakeAuthRepository(userId: null)
      ..failure = const AppFailure(
        code: 'invalid_credentials',
        message: 'Email or password is incorrect.',
        isRetryable: false,
      );
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider
            .overrideWithValue(FakeProfileRepository(null)),
        catalogRepositoryProvider.overrideWithValue(FakeCatalogRepository()),
        customerBookingRepositoryProvider
            .overrideWithValue(FakeCustomerBookingRepository()),
        collectorRepositoryProvider
            .overrideWithValue(FakeCollectorRepository()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SmartKabariApp(),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), 'demo.customer@example.com');
    await tester.enterText(fields.at(1), 'WrongPass123');
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();

    expect(auth.calls, contains('signIn:demo.customer@example.com'));
    expect(find.text('Email or password is incorrect.'), findsOneWidget);
    expect(find.text('demo.customer@example.com'), findsOneWidget);
    expect(find.text('WrongPass123'), findsOneWidget);
  });
}
