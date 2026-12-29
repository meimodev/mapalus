import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';
import 'm_loading.dart';

/// Mapalus DS — Last in a lazy list that has more. Scrolling to it loads the next part of [list], a
/// name in [listWindowProvider].
class MLoadMore extends ConsumerStatefulWidget {
  const MLoadMore(this.list, {super.key});
  final String list;

  @override
  ConsumerState<MLoadMore> createState() => _MLoadMoreState();
}

class _MLoadMoreState extends ConsumerState<MLoadMore> {
  @override
  void initState() {
    super.initState();
    // A provider must not change while the list is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(listWindowProvider(widget.list).notifier).more();
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: 16.h),
    child: Center(child: MLoading(size: 32.w)),
  );
}
