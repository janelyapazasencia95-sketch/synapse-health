import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:synapse_health/features/onboarding/ui/guided_tour_host.dart';
import 'package:synapse_health/features/onboarding/ui/guided_tour_overlay.dart';
import 'package:synapse_health/features/user_profile/ui/widgets/profile_settings_sheet.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows ten targets and remembers completion per account', (
    tester,
  ) async {
    final tabs = <int>[];
    await _mount(tester, onTab: tabs.add);
    for (final stop in TourStop.values) {
      final overlay = tester.widget<GuidedTourOverlay>(
        find.byType(GuidedTourOverlay),
      );
      expect(overlay.title, stop.title);
      expect(overlay.step, stop.index + 1);
      expect(overlay.total, 10);
      expect(overlay.target.isEmpty, isFalse);
      if (stop == TourStop.ranking) {
        expect(overlay.target.top, lessThan(120));
      }
      await tester.tap(
        find.text(stop == TourStop.settings ? 'Listo' : 'Siguiente'),
      );
      await tester.pumpAndSettle();
    }
    expect(tabs, [0, 0, 1, 2, 2, 2, 3, 3, 3, 3]);
    expect(find.byType(GuidedTourOverlay), findsNothing);
    await _mount(tester);
    expect(find.byType(GuidedTourOverlay), findsNothing);
    await _mount(tester, user: 'other');
    expect(find.byType(GuidedTourOverlay), findsOneWidget);
  });

  testWidgets('omitting persists and Settings can replay the completed tour', (
    tester,
  ) async {
    await _mount(tester);
    await tester.tap(find.text('Omitir'));
    await tester.pumpAndSettle();
    await _mount(tester);
    expect(find.byType(GuidedTourOverlay), findsNothing);

    await tester.tap(find.text('Abrir ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver recorrido'));
    await tester.pumpAndSettle();

    expect(find.text('1 de 10'), findsOneWidget);
    await tester.tap(find.text('Omitir'));
    await tester.pumpAndSettle();
    await _mount(tester);
    expect(find.byType(GuidedTourOverlay), findsNothing);
  });

  testWidgets('missing anchor lets people continue after waiting', (
    tester,
  ) async {
    await _mount(tester, showAnchors: false);
    expect(find.byType(GuidedTourOverlay), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(GuidedTourOverlay), findsOneWidget);
    await tester.tap(find.text('Omitir'));
    await tester.pumpAndSettle();
    expect(find.byType(GuidedTourOverlay), findsNothing);
  });
}

Future<void> _mount(
  WidgetTester tester, {
  String user = 'first',
  ValueChanged<int>? onTab,
  bool showAnchors = true,
}) async {
  await tester.pumpWidget(const SizedBox());
  var tab = 0;
  await tester.pumpWidget(
    MaterialApp(
      home: StatefulBuilder(
        builder: (context, refresh) => GuidedTourHost(
          userId: user,
          selectTab: (next) {
            onTab?.call(next);
            refresh(() => tab = next);
          },
          builder: (context, anchors, replay) => Scaffold(
            body: Column(
              children: [
                if (showAnchors)
                  for (final stop in TourStop.values)
                    if (stop.inContent && stop.tab == tab)
                      SizedBox(
                        key: anchors.forStop(stop),
                        width: 120,
                        height: 48,
                      ),
                Expanded(
                  child: Center(
                    child: TextButton(
                      onPressed: () => ProfileSettingsSheet.show(
                        context: context,
                        onReplayTour: replay,
                      ),
                      child: const Text('Abrir ajustes'),
                    ),
                  ),
                ),
                if (showAnchors)
                  Row(
                    children: [
                      for (final key in [
                        anchors.notes,
                        anchors.quizzes,
                        anchors.progress,
                        anchors.profile,
                      ])
                        Expanded(child: SizedBox(key: key, height: 56)),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
