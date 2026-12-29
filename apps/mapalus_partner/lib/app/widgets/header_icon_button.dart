import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// A round button at the top right of a dashboard, longer with a [text].
class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton({
    super.key,
    required this.icon,
    required this.label,
    this.text,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;

  /// For a long press and for screen readers.
  final String label;

  /// Beside the icon.
  final String? text;
  final VoidCallback onTap;

  /// Something is switched on.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? context.colors.brand : context.colors.inkHi;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: text == null ? 40 : null,
            height: 40,
            padding: text == null
                ? null
                : EdgeInsets.symmetric(horizontal: BaseSize.w12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: active ? context.colors.brandTile : context.colors.surface,
              border: Border.all(
                color: active ? context.colors.brand : context.colors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: color),
                if (text case final text?) ...[
                  Gap.w8,
                  Text(
                    text,
                    style: context.text.bodyStrong.copyWith(color: color),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
