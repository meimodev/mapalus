import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — Something is on its way: a light runs over the two peaks of the logo, slow
/// on the climb and fast on the way down. For any place that waits, from a button to a page.
class MLoading extends StatelessWidget {
  const MLoading({super.key, this.size, this.color});

  /// How wide it is. 48 when not given.
  final double? size;

  /// Amber when not given.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final width = size ?? 48.w;
    return Semantics(
      label: 'Memuat',
      child: LoadingClock(
        builder: (_, now) => CustomPaint(
          size: Size(width, width * 0.66),
          painter: _PeaksPainter(now, color ?? context.colors.brandInk),
        ),
      ),
    );
  }
}

/// Builds every frame with a time that is the same all over the app, so that everything that
/// loads moves as one. The time is null, and stays so, for who turned animations off.
class LoadingClock extends StatelessWidget {
  const LoadingClock({super.key, required this.builder});

  final Widget Function(BuildContext context, Duration? now) builder;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return RepeatingAnimationBuilder<double>(
      animatable: Tween(begin: 0, end: 1),
      duration: const Duration(seconds: 1),
      paused: still,
      builder: (context, _, _) => builder(
        context,
        still ? null : SchedulerBinding.instance.currentSystemFrameTimeStamp,
      ),
    );
  }
}

/// How far into the current round of [period] it is, from 0 to 1.
double loadingRound(Duration now, Duration period) =>
    now.inMicroseconds % period.inMicroseconds / period.inMicroseconds;

class _PeaksPainter extends CustomPainter {
  const _PeaksPainter(this.now, this.color);

  final Duration? now;
  final Color color;

  static const _period = Duration(milliseconds: 1700);

  /// How long the light is, as a part of the time from one foot to the other.
  static const _tail = 0.3;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * 0.11;
    final area = (Offset.zero & size).deflate(width / 2);
    // The outline of assets/images/mapalus_logo.svg, with the peaks a little rounded.
    Offset at(double x, double y) =>
        Offset(area.left + area.width * x, area.top + area.height * y);
    final path = Path()..moveTo(at(0, 1).dx, at(0, 1).dy);
    void peak(double x) {
      final before = at(x - 0.04, 0.12);
      final top = at(x, -0.04);
      final after = at(x + 0.04, 0.12);
      path
        ..lineTo(before.dx, before.dy)
        ..quadraticBezierTo(top.dx, top.dy, after.dx, after.dy);
    }

    peak(0.33);
    path.lineTo(at(0.49, 0.5).dx, at(0.49, 0.5).dy);
    peak(0.65);
    path.lineTo(at(1, 1).dx, at(1, 1).dy);

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    final now = this.now;
    if (now == null) {
      canvas.drawPath(path, line);
      return;
    }

    canvas.drawPath(path, line..color = color.withValues(alpha: 0.22));
    final time = loadingRound(now, _period) * (1 + _tail);
    final head = _way(time);
    final tail = _way(time - _tail);
    if (head <= tail) return;
    final ridge = path.computeMetrics().single;
    canvas.drawPath(
      ridge.extractPath(ridge.length * tail, ridge.length * head),
      line..color = color,
    );
  }

  /// How far along the ridge something rolling over it is at [time]. The way is three times
  /// the height of a peak: up, half down, half up, and down.
  static double _way(double time) {
    if (time <= 0) return 0;
    if (time > 0.5) return time >= 1 ? 1 : 1 - _way(1 - time);
    // Enough speed left on the peak to get over it.
    const left = 0.06;
    double fall(double seconds) => pow(seconds + sqrt(left), 2) - left;
    double timeToFall(double depth) => sqrt(depth + left) - sqrt(left);
    final climb = timeToFall(1);
    final seconds = time * 2 * (climb + timeToFall(0.5));
    return (seconds < climb
            ? 1 - fall(climb - seconds)
            : 1 + fall(seconds - climb)) /
        3;
  }

  @override
  bool shouldRepaint(_PeaksPainter old) => old.now != now || old.color != color;
}
