import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'admin_theme.dart';
import 'admin_widgets.dart';

/// Below the last row of a list that has more.
class LoadMoreButton extends ConsumerWidget {
  const LoadMoreButton(this.list, {super.key, required this.loading});
  final String list;
  final bool loading;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.all(AdminSpace.x3),
    child: Center(
      child: AdminButton(
        label: loading ? 'Memuat…' : 'Muat lagi',
        variant: AdminButtonVariant.secondary,
        onPressed: loading
            ? null
            : ref.read(listWindowProvider(list).notifier).more,
      ),
    ),
  );
}
