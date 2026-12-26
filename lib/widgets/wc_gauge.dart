import 'package:material_ui/material_ui.dart';

import '../models/mix_models.dart';

class WcGauge extends StatelessWidget {
  const WcGauge({super.key, required this.wcRatio, required this.status});

  final double wcRatio;
  final WcStatus status;

  Color _statusColor(WcStatus s) {
    switch (s) {
      case WcStatus.none:
        return const Color(0xFF64748B);
      case WcStatus.low:
        return const Color(0xFF0284C7);
      case WcStatus.ideal:
        return const Color(0xFF059669);
      case WcStatus.moderate:
        return const Color(0xFFD97706);
      case WcStatus.high:
        return const Color(0xFFDC2626);
    }
  }

  @override
  Widget build(BuildContext context) {
    final safe = wcRatio.isFinite && wcRatio > 0 ? wcRatio : 0.0;
    final fraction = safe.clamp(0.0, 1.0);
    final accent = _statusColor(status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WATER / CEMENT RATIO',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: Color(0xFF475569),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Ideal structural zone: 0.40 – 0.55',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    safe.toStringAsFixed(2),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: accent,
                      height: 1.05,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final trackWidth = constraints.maxWidth;
            const trackHeight = 16.0;
            const markerSize = 22.0;

            return SizedBox(
              height: markerSize + 6,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    width: trackWidth,
                    height: trackHeight,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const LinearGradient(
                        stops: [0.0, 0.38, 0.42, 0.55, 0.65, 0.78, 1.0],
                        colors: [
                          Color(0xFFBAE6FD),
                          Color(0xFF38BDF8),
                          Color(0xFF34D399),
                          Color(0xFF10B981),
                          Color(0xFFFBBF24),
                          Color(0xFFF87171),
                          Color(0xFFDC2626),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                  // Subtle tick notch at 0.40 and 0.55
                  Positioned(
                    left: trackWidth * 0.40,
                    child: Container(
                      width: 1.5,
                      height: trackHeight,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  Positioned(
                    left: trackWidth * 0.55,
                    child: Container(
                      width: 1.5,
                      height: trackHeight,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: fraction),
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) {
                      final left =
                          (value * trackWidth - markerSize / 2)
                              .clamp(0.0, trackWidth - markerSize);
                      return Positioned(
                        left: left,
                        child: Container(
                          width: markerSize,
                          height: markerSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(color: accent, width: 4),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.35),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _TickLabel('0.0'),
            _TickLabel('0.2'),
            _TickLabel('0.4'),
            _TickLabel('0.6'),
            _TickLabel('0.8'),
            _TickLabel('1.0+'),
          ],
        ),
        if (wcRatio > 1.0) ...[
          const SizedBox(height: 6),
          const Text(
            'Note: W/C ratio exceeds 1.0 (excessive water).',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFFDC2626),
            ),
          ),
        ],
      ],
    );
  }
}

class _TickLabel extends StatelessWidget {
  const _TickLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: Color(0xFF64748B),
      ),
    );
  }
}
