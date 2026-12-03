import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dazdownloader/features/shell/presentation/glass_navigation_bar.dart';

void main() {
  testWidgets('compact capsule keeps all four destinations tappable', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: GlassNavigationBar(
            selectedIndex: 0,
            onDestinationSelected: (index) => selected = index,
          ),
        ),
      ),
    );

    for (final label in ['Accueil', 'Analyse', 'Historique', 'Réglages']) {
      expect(find.text(label), findsOneWidget);
      final target = find.ancestor(
        of: find.text(label),
        matching: find.byType(InkWell),
      );
      expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
    }
    await tester.tap(find.text('Historique'));
    expect(selected, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text fits above the system navigation area', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            padding: EdgeInsets.only(bottom: 34),
            viewPadding: EdgeInsets.only(bottom: 34),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            bottomNavigationBar: GlassNavigationBar(
              selectedIndex: 1,
              analysisBusy: true,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      ),
    );

    final target = find.ancestor(
      of: find.text('Analyse'),
      matching: find.byType(InkWell),
    );
    expect(tester.getBottomLeft(target).dy, lessThanOrEqualTo(640 - 34));
    expect(find.byType(Badge), findsNWidgets(4));
    final badge = tester.widgetList<Badge>(find.byType(Badge));
    expect(badge.where((item) => item.isLabelVisible), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('screen readers get the selected tab and analysis status', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    addTearDown(semantics.dispose);
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: GlassNavigationBar(
            selectedIndex: 1,
            analysisBusy: true,
            onDestinationSelected: (index) => selected = index,
          ),
        ),
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Analyse')),
      matchesSemantics(
        label: 'Analyse',
        value: 'Analyse en cours',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.text('Réglages'));
    expect(selected, 3);
  });
}
