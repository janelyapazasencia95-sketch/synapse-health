import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'guided_tour_overlay.dart';

enum TourStop {
  notes(0, 'Fichas', 'Elige un área y abre una ficha para repasar a tu ritmo.'),
  searchNotes(
    0,
    'Buscar fichas',
    'Escribe el nombre de un área o su código para encontrarla más rápido.',
    inContent: true,
  ),
  quizzes(1, 'Quizzes', 'Elige un tema y pon a prueba lo que sabes.'),
  progress(
    2,
    'Progreso',
    'Mira qué preguntas acertaste y qué temas te conviene repasar.',
  ),
  activity(
    2,
    'Actividad',
    'Después de practicar, aquí puedes revisar tus intentos por área o ver los más recientes.',
    inContent: true,
  ),
  ranking(
    2,
    'Ranking global',
    'Toca este botón para ver tu posición entre los estudiantes.',
    inContent: true,
  ),
  profile(
    3,
    'Perfil',
    'Aquí encuentras tus datos y puedes actualizar tu especialidad.',
  ),
  streak(
    3,
    'Racha de estudio',
    'El número junto a la llama muestra tu racha de estudio en días.',
    inContent: true,
  ),
  editName(
    3,
    'Editar nombre',
    'Toca el lápiz para cambiar el nombre que aparece en tu perfil.',
    inContent: true,
  ),
  settings(
    3,
    'Ajustes',
    'Desde aquí puedes volver a ver este recorrido cuando quieras.',
    inContent: true,
  );

  const TourStop(
    this.tab,
    this.title,
    this.description, {
    this.inContent = false,
  });

  final int tab;
  final String title;
  final String description;
  final bool inContent;
}

class GuidedTourAnchors {
  final notes = GlobalKey();
  final searchNotes = GlobalKey();
  final quizzes = GlobalKey();
  final progress = GlobalKey();
  final activity = GlobalKey();
  final ranking = GlobalKey();
  final profile = GlobalKey();
  final streak = GlobalKey();
  final editName = GlobalKey();
  final settings = GlobalKey();

  GlobalKey forStop(TourStop stop) => switch (stop) {
    TourStop.notes => notes,
    TourStop.searchNotes => searchNotes,
    TourStop.quizzes => quizzes,
    TourStop.progress => progress,
    TourStop.activity => activity,
    TourStop.ranking => ranking,
    TourStop.profile => profile,
    TourStop.streak => streak,
    TourStop.editName => editName,
    TourStop.settings => settings,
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
  var _scrolledToTarget = false;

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
    _scrolledToTarget = false;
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
      if (stop.inContent &&
          !_scrolledToTarget &&
          (rect.top < padding.top || rect.bottom > root.size.height - 90)) {
        _scrolledToTarget = true;
        unawaited(Scrollable.ensureVisible(anchor!, alignment: .12));
        return;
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
