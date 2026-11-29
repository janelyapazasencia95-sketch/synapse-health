import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

part 'guided_tour_card.dart';

const _accent = Color(0xFF116C95);
const _ink = Color(0xFF162F45);
const _muted = Color(0xFF4B6175);
const _dim = Color(0xA3162F45);

class GuidedTourOverlay extends StatelessWidget {
  const GuidedTourOverlay({
    super.key,
    required this.target,
    required this.title,
    required this.description,
    required this.step,
    required this.total,
    required this.onNext,
    required this.onSkip,
  });

  final Rect target;
  final String title;
  final String description;
  final int step;
  final int total;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final viewport = Offset.zero & constraints.biggest;
      final padding = MediaQuery.paddingOf(context);
      final top = padding.top + 12;
      final bottom = viewport.bottom - padding.bottom - 12;
      final left = padding.left + 14;
      final right = viewport.right - padding.right - 14;
      final width = math.min(340.0, right - left);
      final card = Semantics(
        explicitChildNodes: true,
        scopesRoute: true,
        child: FocusScope(
          autofocus: true,
          child: _TourCard(
            title: title,
            description: description,
            step: step,
            total: total,
            onNext: onNext,
            onSkip: onSkip,
          ),
        ),
      );
      if (target.isEmpty || !target.overlaps(viewport)) {
        return Stack(
          fit: StackFit.expand,
          children: [
            const ModalBarrier(dismissible: false, color: _dim),
            Positioned.fromRect(
              rect: Rect.fromLTRB(left, top, right, bottom),
              child: Center(
                child: SizedBox(width: width, child: card),
              ),
            ),
          ],
        );
      }
      final spotlight = target.inflate(5).intersect(viewport);
      final spaceAbove = spotlight.top - top;
      final spaceBelow = bottom - spotlight.bottom;
      final isAbove = spaceAbove >= spaceBelow;
      final gap = math.min(38.0, math.max(spaceAbove, spaceBelow) / 3);
      final cardLeft = (spotlight.center.dx - width / 2)
          .clamp(left, right - width)
          .toDouble();
      final pointerX = spotlight.center.dx
          .clamp(left + 12, right - 12)
          .toDouble();
      return Stack(
        fit: StackFit.expand,
        children: [
          const ModalBarrier(dismissible: false),
          IgnorePointer(child: CustomPaint(painter: _Spotlight(spotlight))),
          Positioned(
            left: pointerX - 16,
            top: isAbove ? spotlight.top - 34 : spotlight.bottom + 2,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: _PointingHand(key: ValueKey(step), isAbove: isAbove),
              ),
            ),
          ),
          Positioned(
            left: cardLeft,
            width: width,
            top: isAbove ? null : spotlight.bottom + gap,
            bottom: isAbove ? viewport.bottom - spotlight.top + gap : null,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.max(
                  0,
                  (isAbove ? spaceAbove : spaceBelow) - gap,
                ),
              ),
              child: card,
            ),
          ),
        ],
      );
    },
  );
}

class _PointingHand extends StatelessWidget {
  const _PointingHand({super.key, required this.isAbove});

  final bool isAbove;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: isAbove ? -6 : 6, end: 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280),
    curve: Curves.easeOutCubic,
    builder: (context, offset, child) =>
        Transform.translate(offset: Offset(0, offset), child: child),
    child: SizedBox.square(
      dimension: 32,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xFFE4F3F9),
          shape: BoxShape.circle,
        ),
        child: Transform.rotate(
          angle: isAbove ? math.pi / 2 : -math.pi / 2,
          child: const Icon(
            CupertinoIcons.hand_point_right,
            color: _accent,
            size: 21,
          ),
        ),
      ),
    ),
  );
}

class _Spotlight extends CustomPainter {
  const _Spotlight(this.target);

  final Rect target;

  @override
  void paint(Canvas canvas, Size size) {
    final rounded = RRect.fromRectAndRadius(target, const Radius.circular(15));
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(rounded),
      Paint()..color = _dim,
    );
    canvas.drawRRect(
      rounded,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xFF58C4E5),
    );
  }

  @override
  bool shouldRepaint(_Spotlight oldDelegate) => oldDelegate.target != target;
}
