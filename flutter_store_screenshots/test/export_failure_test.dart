import 'dart:io';

import 'package:flutter_store_screenshots/flutter_store_screenshots.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('closes the dialog and shows the error when the export fails', (
    tester,
  ) async {
    final previousDir = Directory.current;
    final dir = Directory.systemTemp.createTempSync('export_failure_test');
    Directory.current = dir;
    addTearDown(() {
      Directory.current = previousDir;
      dir.deleteSync(recursive: true);
    });
    // A file in place of the output folder makes the export fail.
    File('screenshots').writeAsStringSync('');

    await tester.pumpWidget(
      FlutterStoreScreenshotsApp(
        locales: const [Locale('en')],
        screenshotSets: [
          ScreenshotSet(
            name: 'Set',
            size: const Size(20, 40),
            storeScreenshots: [
              StoreScreenshot(
                builder: (_) => const ColoredBox(color: Color(0xFFFF0000)),
              ),
            ],
          ),
        ],
      ),
    );
    await tester.tap(find.byTooltip('Export all screenshots'));
    await tester.pump();
    expect(find.text('Exporting screenshots'), findsOneWidget);

    final error = find.textContaining('Export failed after 0 of 1 screenshots');
    for (var i = 0; i < 500 && error.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(seconds: 1));

    expect(error, findsOneWidget);
    expect(find.textContaining('Saved'), findsNothing);
    expect(find.text('Exporting screenshots'), findsNothing);
  });
}
