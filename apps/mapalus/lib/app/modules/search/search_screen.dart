import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

/// Placeholder — SearchScreen widgets deleted, will be rebuilt
class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenWrapper(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_rounded, size: 48, color: BaseColor.muted),
            Gap.h12,
            Text('Cari', style: BaseTypography.heading),
            Gap.h4,
            Text('Segera hadir', style: BaseTypography.small),
          ],
        ),
      ),
    );
  }
}
