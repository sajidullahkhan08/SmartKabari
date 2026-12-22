import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/widgets/widgets.dart';

void main() {
  testWidgets('AppTextField exposes its visible label to TalkBack', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AppTextField(label: 'Email')),
      ),
    );

    final node = tester.getSemantics(find.byType(TextField));
    expect(node.label, contains('Email'));
    handle.dispose();
  });

  testWidgets('KgField exposes its visible label to TalkBack', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: KgField(
              label: 'Newspaper weight', grams: 1000, onChanged: (_) {}),
        ),
      ),
    );

    final node = tester.getSemantics(find.byType(TextField));
    expect(node.label, contains('Newspaper weight'));
    handle.dispose();
  });

  testWidgets('AreaDropdown exposes its label and selected area to TalkBack', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AreaDropdown(value: 'G-11', onChanged: (_) {}),
        ),
      ),
    );

    final node = tester.getSemantics(
      find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == 'Area',
      ),
    );
    expect(node.label, contains('Area'));
    expect(node.value, contains('G-11'));
    handle.dispose();
  });
}
