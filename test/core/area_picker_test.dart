import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/core/widgets/widgets.dart';

class _Harness extends StatefulWidget {
  const _Harness({this.initial});

  final String? initial;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  String? _value;
  String? _lastResult;
  bool _hasResult = false;

  @override
  void initState() {
    super.initState();
    _value = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AreaDropdown(
              value: _value,
              onChanged: (value) => setState(() => _value = value),
            ),
            const SizedBox(height: 12),
            Text('Selected: ${_value ?? 'none'}'),
            Text(
              _hasResult
                  ? "Picker result: '${_lastResult ?? 'null'}'"
                  : 'Picker result: unset',
            ),
            TextButton(
              onPressed: () async {
                final result = await showAreaPicker(
                  context,
                  initial: _value,
                  allowAll: true,
                );
                if (!mounted) return;
                setState(() {
                  _hasResult = true;
                  _lastResult = result;
                  if (result != null) {
                    _value = result.isEmpty ? null : result;
                  }
                });
              },
              child: const Text('Open filter'),
            ),
            if (_value != null)
              IconButton(
                tooltip: 'Clear area filter',
                onPressed: () => setState(() => _value = null),
                icon: const Icon(Icons.close),
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> _pump(WidgetTester tester, {String? initial}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: _Harness(initial: initial),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _sheetField() => find.descendant(
      of: find.byType(AreaPickerSheet),
      matching: find.byType(TextField),
    );

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.physicalSize = const Size(1400, 1600);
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

  testWidgets('opens, filters and selects a sector', (tester) async {
    await _pump(tester);

    await tester.tap(find.byType(AppDropdownField));
    await tester.pumpAndSettle();
    expect(find.byType(AreaPickerSheet), findsOneWidget);
    expect(find.text('Select area'), findsWidgets);

    await tester.enterText(_sheetField().first, 'bani');
    await tester.pumpAndSettle();

    final tile = find.widgetWithText(ListTile, 'Bani Gala');
    expect(tile, findsOneWidget);
    await tester.tap(tile);
    await tester.pumpAndSettle();

    expect(find.byType(AreaPickerSheet), findsNothing);
    expect(find.text('Selected: Bani Gala'), findsOneWidget);
  });

  testWidgets('group chips narrow the idle list', (tester) async {
    await _pump(tester);

    await tester.tap(find.byType(AppDropdownField));
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.text('Rural & suburban'),
      find.byType(FilterChipRow),
      const Offset(-200, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rural & suburban'));
    await tester.pumpAndSettle();

    expect(find.text('Bhara Kahu'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'F-5'), findsNothing);
  });

  testWidgets('manual entry validates and accepts a custom locality',
      (tester) async {
    await _pump(tester);

    await tester.tap(find.byType(AppDropdownField));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Can't find your area? Add it manually"));
    await tester.pumpAndSettle();

    final manual = find.widgetWithText(AppTextField, 'Area name');
    expect(manual, findsOneWidget);

    await tester.enterText(
      find.descendant(of: manual, matching: find.byType(TextField)),
      'A',
    );
    await tester.tap(find.text('Use this area'));
    await tester.pumpAndSettle();

    expect(
      find.text('Enter an area name (2\u201364 characters).'),
      findsOneWidget,
    );
    expect(find.byType(AreaPickerSheet), findsOneWidget);

    await tester.enterText(
      find.descendant(of: manual, matching: find.byType(TextField)),
      'My Custom Locality',
    );
    await tester.tap(find.text('Use this area'));
    await tester.pumpAndSettle();

    expect(find.byType(AreaPickerSheet), findsNothing);
    expect(find.text('Selected: My Custom Locality'), findsOneWidget);
  });

  testWidgets('filter mode returns All areas and can be cleared',
      (tester) async {
    await _pump(tester, initial: 'G-11');
    expect(find.text('Selected: G-11'), findsOneWidget);

    await tester.tap(find.text('Open filter'));
    await tester.pumpAndSettle();

    final allTile = find.widgetWithText(ListTile, 'All areas');
    expect(allTile, findsOneWidget);
    await tester.tap(allTile);
    await tester.pumpAndSettle();

    expect(find.byType(AreaPickerSheet), findsNothing);
    expect(find.text("Picker result: ''"), findsOneWidget);
    expect(find.text('Selected: none'), findsOneWidget);

    // Reset to a real area and clear it with the filter's clear button.
    await tester.tap(find.byType(AppDropdownField));
    await tester.pumpAndSettle();
    await tester.enterText(_sheetField().first, 'bhara');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Bhara Kahu'));
    await tester.pumpAndSettle();
    expect(find.text('Selected: Bhara Kahu'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear area filter'));
    await tester.pumpAndSettle();
    expect(find.text('Selected: none'), findsOneWidget);
  });
}
