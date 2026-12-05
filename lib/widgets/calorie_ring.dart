import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

/// Circular animated calorie progress ring with remaining/over label.
class CalorieRing extends StatefulWidget {
  final int eatenKcal;
  final int budgetKcal;
  final double size;
  final bool isDark;

  const CalorieRing({
    super.key,
    required this.eatenKcal,
    required this.budgetKcal,
    this.size = 196,
    this.isDark = true,
  });

  @override
  State<CalorieRing> createState() => _CalorieRingState();
}

class _CalorieRingState extends State<CalorieRing>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant CalorieRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.eatenKcal != widget.eatenKcal ||
        oldWidget.budgetKcal != widget.budgetKcal ||
        oldWidget.isDark != widget.isDark) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.budgetKcal - widget.eatenKcal;
    final isSurplus = remaining < 0;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _CalorieRingPainter(
                  eatenKcal: widget.eatenKcal,
                  budgetKcal: widget.budgetKcal,
                  progress: _animation.value,
                  strokeWidth: 15.0,
                  isDark: widget.isDark,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${isSurplus ? remaining.abs() : remaining}',
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.8,
                      color: widget.isDark ? Colors.white : AppTheme.ink,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isSurplus
                          ? AppTheme.coral.withValues(alpha: 0.12)
                          : (widget.isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : const Color(0xFFF1EFEA)),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isSurplus ? 'KCAL OVER' : 'KCAL LEFT',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: isSurplus
                            ? AppTheme.coral
                            : (widget.isDark
                                ? const Color(0xFFB0B0BE)
                                : const Color(0xFF6E6E7C)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  final int eatenKcal;
  final int budgetKcal;
  final double progress;
  final double strokeWidth;
  final bool isDark;

  _CalorieRingPainter({
    required this.eatenKcal,
    required this.budgetKcal,
    required this.progress,
    required this.strokeWidth,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = isDark ? const Color(0xFF252532) : const Color(0xFFEFECE5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    final double ratio =
        budgetKcal > 0 ? (eatenKcal / budgetKcal).clamp(0.0, 1.0) : 0.0;
    final double sweepAngle = 2 * 3.1415926535 * ratio * progress;
    const double startAngle = -3.1415926535 / 2;

    final isSurplus = eatenKcal > budgetKcal;
    final activePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    if (sweepAngle > 0.01) {
      if (isSurplus) {
        activePaint.color = AppTheme.coral;
      } else {
        activePaint.shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + sweepAngle,
          colors: isDark
              ? const [Color(0xFFD4FF66), Color(0xFF8CE615)]
              : const [Color(0xFFB2F042), Color(0xFF6CD410)],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      }

      if (isDark) {
        final glowPaint = Paint()
          ..color = (isSurplus ? AppTheme.coral : AppTheme.lime)
              .withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth + 6
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
          ..strokeCap = StrokeCap.round;

        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          startAngle,
          sweepAngle,
          false,
          glowPaint,
        );
      }

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) {
    return oldDelegate.eatenKcal != eatenKcal ||
        oldDelegate.budgetKcal != budgetKcal ||
        oldDelegate.progress != progress ||
        oldDelegate.isDark != isDark;
  }
}
