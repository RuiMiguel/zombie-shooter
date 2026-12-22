import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/view/zombie_style.dart';

/// The player's health as a bar of blood that drains, with no number.
///
/// A screen reader hears [label] instead.
class HealthBar extends StatelessWidget {
  const new({
    required this.health,
    required this.maxHealth,
    required this.label,
    super.key,
  });

  final int health;
  final int maxHealth;
  final String label;

  /// Height of the bar, drips included.
  static const height = 28.0;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: label,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: (health / maxHealth).clamp(0, 1)),
        duration: still ? Duration.zero : const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        builder: (context, fraction, _) => CustomPaint(
          size: const Size(double.infinity, height),
          painter: _BloodPainter(fraction),
        ),
      ),
    );
  }
}

class _BloodPainter extends CustomPainter {
  const new(this.fraction);

  /// How full the bar is, 0 to 1.
  final double fraction;

  static const _barHeight = 18.0;

  /// Where blood drips below the bar, as fractions of its width, and how far.
  static const _drips = [(0.08, 9.0), (0.27, 5.0), (0.52, 8.0), (0.78, 6.0)];

  @override
  void paint(Canvas canvas, Size size) {
    final track = RRect.fromLTRBR(
      0,
      0,
      size.width,
      _barHeight,
      const Radius.circular(3),
    );
    canvas.drawRRect(track, Paint()..color = const Color(0xFF26120F));

    final filled = size.width * fraction;
    // Nearly dead, the blood turns bright.
    final low = fraction <= 0.3;
    final blood = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          ZombieColors.freshBlood,
          if (low) ZombieColors.freshBlood else ZombieColors.blood,
          const Color(0xFF5A060B),
        ],
      ).createShader(const Rect.fromLTWH(0, 0, 1, _barHeight));
    final edge = Path()
      ..moveTo(0, 0)
      ..lineTo(filled, 0);
    // A torn right edge.
    const teeth = 4;
    for (var i = 1; i <= teeth; i++) {
      final inset = i.isOdd ? math.min(6, filled) : 0;
      edge.lineTo(filled - inset, _barHeight * i / teeth);
    }
    edge
      ..lineTo(0, _barHeight)
      ..close();
    canvas.drawPath(edge, blood);

    final drop = Paint()..color = const Color(0xFF7A0A10);
    for (final (at, length) in _drips) {
      final x = size.width * at;
      if (x > filled - 6) continue;
      canvas
        ..drawRect(Rect.fromLTWH(x, _barHeight - 1, 4, length - 2), drop)
        ..drawCircle(Offset(x + 2, _barHeight + length - 3), 2.5, drop);
    }

    canvas.drawRRect(
      track,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = ZombieColors.bone.withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(_BloodPainter old) => old.fraction != fraction;
}
