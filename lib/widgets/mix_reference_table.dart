import 'package:material_ui/material_ui.dart';

import '../models/mix_models.dart';

class MixReferenceTable extends StatelessWidget {
  const MixReferenceTable({
    super.key,
    required this.pansPerBag,
    this.matchedIndex,
    this.rangeStartIndex,
    this.rangeEndIndex,
    this.compact = false,
  });

  final double pansPerBag;
  final int? matchedIndex;
  final int? rangeStartIndex;
  final int? rangeEndIndex;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final safePans = pansPerBag > 0 ? pansPerBag : 1.0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD8E2EE), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0B4F9C), Color(0xFF1565C0)],
              ),
            ),
            child: Row(
              children: [
                const Expanded(
                  flex: 2,
                  child: Text(
                    'GRADE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const Expanded(
                  flex: 3,
                  child: Text(
                    'RATIO (C : S : A)',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                if (!compact)
                  Expanded(
                    flex: 4,
                    child: Text(
                      'PER 1 BAG (${formatMixNumber(safePans)} pans)',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ...List.generate(kNominalMixes.length, (i) {
            final mix = kNominalMixes[i];
            final isExact = matchedIndex == i;
            final isRange = rangeStartIndex == i || rangeEndIndex == i;

            Color bg = i.isEven ? Colors.white : const Color(0xFFF8FAFC);
            Color gradeColor = const Color(0xFF0F172A);
            Color ratioColor = const Color(0xFF334155);
            BorderSide leftAccent = BorderSide.none;

            if (isExact) {
              bg = const Color(0xFFE0EEFF);
              gradeColor = const Color(0xFF0B4F9C);
              ratioColor = const Color(0xFF0B4F9C);
              leftAccent = const BorderSide(color: Color(0xFF0B4F9C), width: 4);
            } else if (isRange) {
              bg = const Color(0xFFFEF3C7);
              gradeColor = const Color(0xFFB45309);
              ratioColor = const Color(0xFF92400E);
              leftAccent = const BorderSide(color: Color(0xFFD97706), width: 4);
            }

            final sandPans = mix.sandPansForBags(1, safePans);
            final aggPans = mix.aggPansForBags(1, safePans);

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: bg,
                border: Border(
                  top: const BorderSide(color: Color(0xFFE2E8F0)),
                  left: leftAccent,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Row(
                      children: [
                        Text(
                          mix.grade,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: gradeColor,
                          ),
                        ),
                        if (isExact) ...[
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: Color(0xFF0B4F9C),
                          ),
                        ] else if (isRange) ...[
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.swap_vert_rounded,
                            size: 16,
                            color: Color(0xFFD97706),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      mix.ratioText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: ratioColor,
                      ),
                    ),
                  ),
                  if (!compact)
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${formatMixNumber(sandPans)}S : ${formatMixNumber(aggPans)}A pans',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: isExact
                                  ? const Color(0xFF0B4F9C)
                                  : isRange
                                  ? const Color(0xFFB45309)
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            mix.typicalUse,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
