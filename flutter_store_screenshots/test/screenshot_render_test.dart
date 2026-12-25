import 'package:flutter_store_screenshots/flutter_store_screenshots.dart';
import 'package:flutter_store_screenshots/src/widgets/store_screenshot.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpScreenshot(WidgetTester tester, StoreScreenshot screenshot) {
    return tester.pumpWidget(
      MaterialApp(
        home: ScreenshotRender(
          locale: const Locale('en'),
          size: const Size(200, 400),
          pixelDensity: 1,
          builder: screenshot.builder,
        ),
      ),
    );
  }

  StoreScreenshot screenshotOf(Widget screen) => StoreScreenshot(
    builder: (_) => ScreenshotContent(builder: (_) => screen),
  );

  testWidgets('shows the new screen when the screenshot is swapped', (
    tester,
  ) async {
    await pumpScreenshot(tester, screenshotOf(const Text('login')));
    expect(find.text('login'), findsOneWidget);

    await pumpScreenshot(tester, screenshotOf(const Text('home')));
    expect(find.text('login'), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('does not carry screen state over to the next screenshot', (
    tester,
  ) async {
    await pumpScreenshot(tester, screenshotOf(const _InitialValue('first')));
    await pumpScreenshot(tester, screenshotOf(const _InitialValue('second')));
    expect(find.text('second'), findsOneWidget);
  });

  testWidgets('keeps screen state when the same screenshot is rebuilt', (
    tester,
  ) async {
    final screenshot = screenshotOf(const _InitialValue('same'));
    await pumpScreenshot(tester, screenshot);
    final state = tester.state(find.byType(_InitialValue));

    await pumpScreenshot(tester, screenshot);
    expect(tester.state(find.byType(_InitialValue)), same(state));
  });
}

/// Reads its value only once, like screens that set up state in `initState`.
class _InitialValue extends StatefulWidget {
  const _InitialValue(this.value);

  final String value;

  @override
  State<_InitialValue> createState() => _InitialValueState();
}

class _InitialValueState extends State<_InitialValue> {
  late final String _value = widget.value;

  @override
  Widget build(BuildContext context) => Text(_value);
}
