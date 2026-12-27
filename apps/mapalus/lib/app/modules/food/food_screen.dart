import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

/// Placeholder — FoodScreen widgets deleted, will be rebuilt
class FoodScreen extends StatelessWidget {
  const FoodScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenWrapper(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.restaurant_rounded,
              size: 48,
              color: context.colors.inkLo,
            ),
            Gap.h12,
            Text('Food', style: context.text.h3),
            Gap.h4,
            Text('Segera hadir', style: context.text.small),
          ],
        ),
      ),
    );
  }
}
