import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dazdownloader/app.dart';
import 'package:dazdownloader/features/download/presentation/download_controller.dart';
import 'package:dazdownloader/features/download/domain/media_models.dart';
import 'package:dazdownloader/features/history/data/download_history.dart';

import 'support/test_media_engine.dart';

void main() {
  setUp(() {
    // The home screen shows a spinner until the native history answers. With
    // no handler the channel call never completes in a test, so the spinner
    // animates forever and pumpAndSettle times out.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          DownloadHistory.channel,
          (call) async => call.method == 'history' ? <dynamic>[] : null,
        );
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DownloadHistory.channel, null);
  });

  testWidgets('renders the home experience', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: DazDownloaderApp()));
    await tester.pumpAndSettle();

    expect(find.text('Loady'), findsOneWidget);
    expect(find.text('Analyser le lien'), findsOneWidget);
    expect(find.text('Plateformes prises en charge'), findsOneWidget);
  });

  testWidgets('the platform grid fits the narrowest phones', (tester) async {
    // The compact tiles are square, so a 320pt-wide screen leaves very little
    // room for a name like "Instagram". Overflow stripes must never appear.
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: DazDownloaderApp()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // A SingleChildScrollView lays its whole child out, so every tile is
    // measured even below the fold — which is where an overflow would show.
    for (final platform in MediaPlatform.values) {
      expect(find.text(platform.label), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('analysis remains available while navigating between tabs', (
    tester,
  ) async {
    final engine = TestMediaEngine()
      ..resolveCompleter = Completer<MediaPreview>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [mediaEngineProvider.overrideWithValue(engine)],
        child: const DazDownloaderApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField),
      'https://www.reddit.com/r/test/comments/abc123/video/',
    );
    await tester.tap(find.text('Analyser le lien'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.text('Analyse du lien et des formats disponibles…'),
      findsOneWidget,
    );
    expect(engine.resolveCalls, 1);

    await tester.tap(find.text('Historique'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Analyse').first);
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.text('Analyse du lien et des formats disponibles…'),
      findsOneWidget,
    );
    expect(engine.resolveCalls, 1);
    await engine.events.close();
  });
}
