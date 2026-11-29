import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'guided_tour_overlay.dart';

enum TourStop {
  notes(0, 'Fichas', 'Elige un área y abre una ficha para repasar a tu ritmo.'),
  quizzes(1, 'Quizzes', 'Elige un tema y pon a prueba lo que sabes.'),
  progress(
    2,
    'Progreso',
    'Mira qué preguntas acertaste y qué temas te conviene repasar.',
  ),
  ranking(
    2,
    'Ranking global',
    'Toca este botón para ver tu posición entre los estudiantes.',
  );

  const TourStop(this.tab, this.title, this.description);

  final int tab;
  final String title;
  final String description;
}

class GuidedTourAnchors {
  final notes = GlobalKey();
  final quizzes = GlobalKey();
  final progress = GlobalKey();
  final ranking = GlobalKey();

  GlobalKey forStop(TourStop stop) => switch (stop) {
    TourStop.notes => notes,
    TourStop.quizzes => quizzes,
    TourStop.progress => progress,
    TourStop.ranking => ranking,
  };
}

class GuidedTourHost extends StatefulWidget {
  const GuidedTourHost({
    super.key,
    required this.userId,
    required this.selectTab,
    required this.builder,
    this.autoStart = true,
  });

  final String userId;
  final ValueChanged<int> selectTab;
  final Widget Function(BuildContext, GuidedTourAnchors, VoidCallback) builder;
  final bool autoStart;

  @override
  State<GuidedTourHost> createState() => _GuidedTourHostState();
}

class _GuidedTourHostState extends State<GuidedTourHost> {
  final _anchors = GuidedTourAnchors();
  final _surface = GlobalKey();
  TourStop? _stop;
  Rect? _target;
  Timer? _layoutTimer;
  var _scrolledToRanking = false;

  String get _preferenceKey => 'guided_tour_v1_done_${widget.userId}';

  @override
  void initState() {
    super.initState();
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _offerTour());
    }
  }

  Future<void> _offerTour() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (!mounted || preferences.getBool(_preferenceKey) == true) return;
      if (_stop == null && (ModalRoute.of(context)?.isCurrent ?? true)) {
        _show(TourStop.notes);
      }
    } catch (error) {
      debugPrint('Could not read the guided tour preference: $error');
    }
  }

  void _show(TourStop stop) {
    _layoutTimer?.cancel();
    _scrolledToRanking = false;
    setState(() {
      _stop = stop;
      _target = null;
    });
    widget.selectTab(stop.tab);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateTarget(stop));
    _layoutTimer = Timer.periodic(
      const Duration(milliseconds: 80),
      (timer) => _updateTarget(stop, allowFallback: timer.tick >= 25),
    );
  }

  void _updateTarget(TourStop stop, {bool allowFallback = false}) {
    if (!mounted || _stop != stop) return;
    final anchor = _anchors.forStop(stop).currentContext;
    final root = _surface.currentContext?.findRenderObject();
    final box = anchor?.findRenderObject();
    if (root is RenderBox && box is RenderBox && box.hasSize && root.hasSize) {
      final rect = box.localToGlobal(Offset.zero, ancestor: root) & box.size;
      final padding = MediaQuery.paddingOf(context);
      if (stop == TourStop.ranking &&
          !_scrolledToRanking &&
          (rect.top < padding.top || rect.bottom > root.size.height - 90)) {
        _scrolledToRanking = true;
        unawaited(Scrollable.ensureVisible(anchor!, alignment: .12));
      }
      if ((Offset.zero & root.size).overlaps(rect) && !_almostEqual(rect)) {
        setState(() => _target = rect);
      }
    }
    if (_target == null && allowFallback) {
      setState(() => _target = Rect.zero);
    }
  }

  bool _almostEqual(Rect rect) {
    final target = _target;
    return target != null &&
        (target.topLeft - rect.topLeft).distance < .5 &&
        (target.bottomRight - rect.bottomRight).distance < .5;
  }

  Future<void> _finish() async {
    _layoutTimer?.cancel();
    setState(() => _stop = null);
    try {
      final key = _preferenceKey;
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(key, true);
    } catch (error) {
      debugPrint('Could not save the guided tour preference: $error');
    }
  }

  @override
  void dispose() {
    _layoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stop = _stop;
    final target = _target;
    return PopScope(
      canPop: stop == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _stop != null) unawaited(_finish());
      },
      child: Stack(
        key: _surface,
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            excluding: stop != null,
            child: ExcludeFocus(
              excluding: stop != null,
              child: widget.builder(
                context,
                _anchors,
                () => _show(TourStop.notes),
              ),
            ),
          ),
          if (stop != null && target == null)
            const ModalBarrier(dismissible: false),
          if (stop != null && target != null)
            GuidedTourOverlay(
              target: target,
              title: stop.title,
              description: stop.description,
              step: stop.index + 1,
              total: TourStop.values.length,
              onNext: () {
                if (stop == TourStop.values.last) {
                  unawaited(_finish());
                } else {
                  _show(TourStop.values[stop.index + 1]);
                }
              },
              onSkip: _finish,
            ),
        ],
      ),
    );
  }
}
