import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

class ScreenWrapper extends StatelessWidget {
  const ScreenWrapper({
    super.key,
    required this.child,
    this.backgroundColor,
    this.padding,
  });

  final Widget child;
  final Color? backgroundColor;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final background = backgroundColor ?? context.colors.canvas;
    // The page sits inside the safe area, so the strips around it need the color too.
    return ColoredBox(
      color: background,
      child: SafeArea(
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          backgroundColor: background,
          body: Padding(
            padding: padding ?? EdgeInsets.only(top: BaseSize.h24),
            child: child,
          ),
        ),
      ),
    );
  }
}
