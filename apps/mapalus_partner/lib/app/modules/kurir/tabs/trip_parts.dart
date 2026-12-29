import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// A stop of the trip, with a line down to the [next] one.
class TripStop extends StatelessWidget {
  const TripStop({
    super.key,
    required this.icon,
    required this.label,
    this.active = false,
    this.location,
    this.text,
    this.next = false,
  });

  final IconData icon;
  final String label;

  /// Where the kurir goes now.
  final bool active;
  final Location? location;

  /// In place of a [location].
  final String? text;
  final bool next;

  @override
  Widget build(BuildContext context) {
    final quiet = context.text.small.copyWith(color: context.colors.inkLo);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Icon(
                icon,
                size: 18,
                color: active ? context.colors.brand : context.colors.inkLo,
              ),
              if (next)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: EdgeInsets.symmetric(vertical: 2.h),
                    color: context.colors.borderStrong,
                  ),
                ),
            ],
          ),
          Gap.w12,
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: next ? 16.h : 8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: quiet),
                  if (location case final location?) ...[
                    Text(location.place, style: context.text.bodyMedium),
                    if (location.detail.isNotEmpty)
                      Text(location.detail, style: quiet),
                  ] else if (text case final text?)
                    Text(text, style: context.text.bodyMedium),
                ],
              ),
            ),
          ),
          if (location case final location?)
            Align(alignment: Alignment.topRight, child: MapButton(location)),
        ],
      ),
    );
  }
}

/// An amount or a number, under its name.
class Figure extends StatelessWidget {
  const Figure({
    super.key,
    required this.label,
    required this.value,
    this.size = 18,
  });

  final String label;
  final String value;
  final double size;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: context.text.small.copyWith(color: context.colors.inkLo),
      ),
      // Smaller rather than cut off: it is money.
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          softWrap: false,
          style: context.text.displayMd.tabular.copyWith(
            fontSize: size.sp,
            height: 32 / size,
            letterSpacing: 0,
          ),
        ),
      ),
    ],
  );
}
