import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';
import 'm_loading.dart';

/// Mapalus DS — Holds the place of what is on its way. One light crosses every block on the
/// screen together, as steep as the slopes of [MLoading].
class MSkeleton extends StatelessWidget {
  const MSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.radius = 8,
    this.child,
  });

  final double? width;

  /// Null to be as high as there is room for.
  final double? height;
  final double radius;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height?.h,
    child: LoadingClock(
      builder: (context, now) => CustomPaint(
        size: Size.infinite,
        painter: _BlockPainter(
          now,
          block: context.colors.skeleton,
          light: Color.lerp(
            context.colors.surfaceHi,
            context.colors.brand,
            0.22,
          )!,
          radius: Radius.circular(radius.r),
          screen: MediaQuery.sizeOf(context),
          // Where the block is on the screen is known only once it is drawn.
          origin: () => (context.findRenderObject()! as RenderBox)
              .localToGlobal(Offset.zero),
        ),
        child: child,
      ),
    ),
  );
}

class _BlockPainter extends CustomPainter {
  const _BlockPainter(
    this.now, {
    required this.block,
    required this.light,
    required this.radius,
    required this.screen,
    required this.origin,
  });

  final Duration? now;
  final Color block;
  final Color light;
  final Radius radius;
  final Size screen;
  final Offset Function() origin;

  static const _period = Duration(milliseconds: 2200);

  /// The way the light goes: square to the slopes of the logo.
  static const _along = Offset(0.874, 0.486);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = block;
    if (now case final now?) {
      final half = screen.width * 0.45;
      final end = screen.width * _along.dx + screen.height * _along.dy + half;
      final middle = -half + (end + half) * loadingRound(now, _period);
      final here = origin();
      paint.shader = ui.Gradient.linear(
        _along * (middle - half) - here,
        _along * (middle + half) - here,
        [block, light, block],
        const [0, 0.5, 1],
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      paint,
    );
  }

  @override
  bool shouldRepaint(_BlockPainter old) =>
      old.now != now ||
      old.block != block ||
      old.light != light ||
      old.radius != radius ||
      old.screen != screen;
}
