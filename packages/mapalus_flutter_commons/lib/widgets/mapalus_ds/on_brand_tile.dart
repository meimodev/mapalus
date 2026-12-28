import 'package:flutter/material.dart';

import '../../shared/shared.dart';

/// What lies on a card or row in [AppColors.brandTile]. That is dark in both modes, so everything
/// in [builder] reads the dark colors.
///
/// Take the color of the card itself from outside, or in light it is the amber tint again.
class OnBrandTile extends StatelessWidget {
  const OnBrandTile({super.key, this.active = true, required this.builder});

  /// False for a card that is not the chosen one.
  final bool active;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: active ? theme.copyWith(extensions: [AppColors.dark]) : theme,
      child: Builder(builder: builder),
    );
  }
}
