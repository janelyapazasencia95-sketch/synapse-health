part of 'guided_tour_overlay.dart';

class _TourCard extends StatelessWidget {
  const _TourCard({
    required this.title,
    required this.description,
    required this.step,
    required this.total,
    required this.onNext,
    required this.onSkip,
  });

  final String title;
  final String description;
  final int step;
  final int total;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFF8FBFD),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: Color(0xFFD9E4ED)),
    ),
    clipBehavior: Clip.antiAlias,
    child: SingleChildScrollView(
      key: ValueKey(step),
      primary: false,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFE4F3F9),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Text(
                '$step de $total',
                style: const TextStyle(
                  color: _accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 7),
          Semantics(
            header: true,
            namesRoute: true,
            liveRegion: true,
            child: Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(color: _muted, fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  onPressed: onSkip,
                  style: TextButton.styleFrom(
                    foregroundColor: _muted,
                    minimumSize: const Size(48, 48),
                  ),
                  child: const Text('Omitir'),
                ),
                FilledButton(
                  onPressed: onNext,
                  style: FilledButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                  ),
                  child: Text(step == total ? 'Listo' : 'Siguiente'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
