import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_health/features/onboarding/ui/guided_tour_overlay.dart';

void main() {
  testWidgets('anchors the card clear of bottom and top targets', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(340, 580));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final isBottomTarget in [true, false]) {
      final target = Rect.fromLTWH(260, isBottomTarget ? 490 : 68, 64, 48);
      await tester.pumpWidget(_app(target: target));
      await tester.pumpAndSettle();
      final title = tester.getRect(find.text('Quizzes'));
      final next = tester.getRect(find.text('Siguiente'));
      expect(find.text('2 de 4'), findsOneWidget);
      if (isBottomTarget) {
        expect(next.bottom, lessThan(target.top));
      } else {
        expect(title.top, greaterThan(target.bottom));
      }
    }
  });

  testWidgets('keeps final and skip actions usable with large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 420));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var finishes = 0;
    var skips = 0;
    await tester.pumpWidget(
      _app(
        target: Rect.zero,
        step: 4,
        textScale: 2.5,
        onNext: () => finishes++,
        onSkip: () => skips++,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Listo'));
    await tester.tap(find.text('Listo'));
    await tester.ensureVisible(find.text('Omitir'));
    await tester.tap(find.text('Omitir'));
    expect(finishes, 1);
    expect(skips, 1);
  });
}

Widget _app({
  required Rect target,
  int step = 2,
  double textScale = 1,
  VoidCallback? onNext,
  VoidCallback? onSkip,
}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: true,
      ),
      child: GuidedTourOverlay(
        target: target,
        title: 'Quizzes',
        description: 'Toca aquí para practicar y comprobar cuánto aprendiste.',
        step: step,
        total: 4,
        onNext: onNext ?? () {},
        onSkip: onSkip ?? () {},
      ),
    ),
  ),
);
