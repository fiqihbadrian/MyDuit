import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Interactive HSV color wheel.
/// Dragging selects hue (angle) + saturation (radius).
/// Brightness (value) is controlled externally via [value].
class ColorWheel extends StatefulWidget {
  final double hue;        // 0-360
  final double saturation; // 0-1
  final double value;      // 0-1
  final double size;       // wheel diameter in px
  final ValueChanged<Color> onChanged;

  const ColorWheel({
    super.key,
    required this.hue,
    required this.saturation,
    required this.value,
    this.size = 200,
    required this.onChanged,
  });

  @override
  State<ColorWheel> createState() => _ColorWheelState();
}

class _ColorWheelState extends State<ColorWheel> {
  void _updateFromPosition(Offset pos, double size) {
    final center = Offset(size / 2, size / 2);
    final dx = pos.dx - center.dx;
    final dy = pos.dy - center.dy;
    final radius = size / 2;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist > radius) return;

    // angle: 0deg = top, clockwise
    final angle = math.atan2(dy, dx);
    final hue = (angle * 180 / math.pi + 90 + 360) % 360;
    final sat = (dist / radius).clamp(0.0, 1.0);

    widget.onChanged(HSVColor.fromAHSV(1, hue, sat, widget.value).toColor());
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final center = Offset(size / 2, size / 2);
    final angle = (widget.hue - 90) * math.pi / 180;
    final radius = (size / 2) * widget.saturation;
    final handlePos =
        center + Offset(math.cos(angle), math.sin(angle)) * radius;

    return GestureDetector(
      onPanDown: (d) => _updateFromPosition(d.localPosition, size),
      onPanUpdate: (d) => _updateFromPosition(d.localPosition, size),
      child: CustomPaint(
        size: Size.square(size),
        painter: _ColorWheelPainter(
          hue: widget.hue,
          sat: widget.saturation,
          value: widget.value,
          handlePos: handlePos,
        ),
      ),
    );
  }
}

class _ColorWheelPainter extends CustomPainter {
  final double hue;
  final double sat;
  final double value;
  final Offset handlePos;

  _ColorWheelPainter({
    required this.hue,
    required this.sat,
    required this.value,
    required this.handlePos,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Hue ring: all hues at full saturation, at current brightness
    final sweepShader = SweepGradient(
      startAngle: 0,
      endAngle: math.pi * 2,
      colors: [
        HSVColor.fromAHSV(1, 0, 1, value).toColor(),
        HSVColor.fromAHSV(1, 60, 1, value).toColor(),
        HSVColor.fromAHSV(1, 120, 1, value).toColor(),
        HSVColor.fromAHSV(1, 180, 1, value).toColor(),
        HSVColor.fromAHSV(1, 240, 1, value).toColor(),
        HSVColor.fromAHSV(1, 300, 1, value).toColor(),
        HSVColor.fromAHSV(1, 360, 1, value).toColor(),
      ],
    ).createShader(rect);
    canvas.drawCircle(center, radius, Paint()..shader = sweepShader);

    // Saturation overlay: neutral (gray) at center -> transparent at edge
    final neutral = HSVColor.fromAHSV(1, hue, 0, value).toColor();
    final overlayShader = RadialGradient(
      colors: [neutral, neutral.withValues(alpha: 0)],
      stops: const [0.0, 1.0],
    ).createShader(rect);
    canvas.drawCircle(center, radius, Paint()..shader = overlayShader);

    // Ring border
    canvas.drawCircle(
      center,
      radius - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0x3DFFFFFF),
    );

    // Handle: white ring + selected color center
    final selected = HSVColor.fromAHSV(1, hue, sat, value).toColor();
    canvas.drawCircle(handlePos, 12, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(
      handlePos,
      12,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = selected,
    );
    canvas.drawCircle(handlePos, 8, Paint()..color = selected);
  }

  @override
  bool shouldRepaint(covariant _ColorWheelPainter oldDelegate) {
    return oldDelegate.hue != hue ||
        oldDelegate.sat != sat ||
        oldDelegate.value != value ||
        oldDelegate.handlePos != handlePos;
  }
}
