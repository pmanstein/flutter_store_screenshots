import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_store_screenshots/flutter_store_screenshots.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _colors = {
  'en': Color(0xFFFF0000),
  'nl': Color(0xFF00FF00),
  'de': Color(0xFF0000FF),
};

void main() {
  testWidgets('exports the right locale when delegates load right away', (
    tester,
  ) async {
    await _expectLocalizedExport(tester, loadDelay: null);
  });

  testWidgets('exports the right locale when delegates load slowly', (
    tester,
  ) async {
    await _expectLocalizedExport(
      tester,
      loadDelay: const Duration(milliseconds: 50),
    );
  });
}

Future<void> _expectLocalizedExport(
  WidgetTester tester, {
  required Duration? loadDelay,
}) async {
  final previousDir = Directory.current;
  final dir = Directory.systemTemp.createTempSync('export_locale_test');
  Directory.current = dir;
  addTearDown(() {
    Directory.current = previousDir;
    dir.deleteSync(recursive: true);
  });

  final canvas = StoreScreenshot(
    name: 'color',
    builder: (context) => ColoredBox(color: _LocaleColor.of(context)),
  );
  await tester.pumpWidget(
    FlutterStoreScreenshotsApp(
      locales: const [Locale('en'), Locale('nl'), Locale('de')],
      localizationsDelegates: [_LocaleColorDelegate(loadDelay)],
      screenshotSets: [
        ScreenshotSet(
          name: 'Set',
          size: const Size(20, 40),
          storeScreenshots: [
            canvas,
            StoreScreenshot(
              name: 'pinned',
              locale: const Locale('nl'),
              builder: canvas.builder,
            ),
          ],
        ),
      ],
    ),
  );
  // Let the asynchronous delegate load the initial locale.
  await _pumpUntil(tester, find.byTooltip('Export all screenshots'));
  await tester.tap(find.byTooltip('Export all screenshots'));
  await _pumpUntil(tester, find.textContaining('Saved 6 screenshots'));

  for (final locale in _colors.keys) {
    expect(
      await _exportedColor(tester, 'screenshots/Set/$locale/01_color.png'),
      _colors[locale],
      reason: '01_color.png for $locale',
    );
    expect(
      await _exportedColor(tester, 'screenshots/Set/$locale/02_pinned.png'),
      _colors['nl'],
      reason: '02_pinned.png for $locale',
    );
  }
}

/// Pumps frames while letting real async work (file IO, image encoding) run.
Future<void> _pumpUntil(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 500 && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(finder, findsOneWidget);
}

/// Returns the color of the first pixel of the exported image at [path].
Future<Color> _exportedColor(WidgetTester tester, String path) async {
  final color = await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
    final image = (await codec.getNextFrame()).image;
    final rgba = (await image.toByteData())!;
    return Color.fromARGB(
      rgba.getUint8(3),
      rgba.getUint8(0),
      rgba.getUint8(1),
      rgba.getUint8(2),
    );
  });
  return color!;
}

class _LocaleColor {
  const _LocaleColor(this.color);

  final Color color;

  static Color of(BuildContext context) =>
      Localizations.of<_LocaleColor>(context, _LocaleColor)!.color;
}

/// Loads after [loadDelay], or within the same frame when it is null, like an
/// `async` load method that does not wait for anything.
class _LocaleColorDelegate extends LocalizationsDelegate<_LocaleColor> {
  const _LocaleColorDelegate(this.loadDelay);

  final Duration? loadDelay;

  @override
  bool isSupported(Locale locale) => _colors.containsKey(locale.languageCode);

  @override
  Future<_LocaleColor> load(Locale locale) async {
    final delay = loadDelay;
    if (delay != null) await Future<void>.delayed(delay);
    return _LocaleColor(_colors[locale.languageCode]!);
  }

  @override
  bool shouldReload(_LocaleColorDelegate old) => false;
}
