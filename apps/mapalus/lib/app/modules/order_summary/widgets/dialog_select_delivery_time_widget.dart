import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

import 'widgets.dart';

typedef OnValueSelectedCallbackDeliveryTimeTypeDef = void Function(
    DeliveryTime value, String title);

Future<T?> showDialogDeliveryTimeWidget<T>({
  required BuildContext context,
  required OnValueSelectedCallbackDeliveryTimeTypeDef onValueSelected,
}) async {
  return showModalBottomSheet<T>(
    context: context,
    builder: (context) => ProviderScope(
      child: DialogSelectDeliveryTimeWidget(
        onValueSelected: onValueSelected,
      ),
    ),
  );
}

class DialogSelectDeliveryTimeWidget extends ConsumerStatefulWidget {
  const DialogSelectDeliveryTimeWidget({
    super.key,
    required this.onValueSelected,
  });

  final OnValueSelectedCallbackDeliveryTimeTypeDef onValueSelected;

  @override
  ConsumerState<DialogSelectDeliveryTimeWidget> createState() =>
      _DialogSelectDeliveryTimeWidgetState();
}

class _DialogSelectDeliveryTimeWidgetState
    extends ConsumerState<DialogSelectDeliveryTimeWidget>
    with SingleTickerProviderStateMixin {
  List<DeliveryTime> times = <DeliveryTime>[];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    populateTimes();
  }

  void populateTimes() async {
    setState(() {
      loading = true;
    });
    final appRepo = ref.read(appRepoProvider);
    times = await appRepo.getDeliveryTimes();
    setState(() {
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return BottomSheet(
      enableDrag: false,
      showDragHandle: false,
      builder: (context) => LoadingWrapper(
        loading: loading,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: BaseSize.w24,
            vertical: BaseSize.w24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Waktu Pengantaran',
                textAlign: TextAlign.center,
                style: BaseTypography.bodyMedium,
              ),
              Gap.h12,
              ListView.separated(
                shrinkWrap: true,
                itemCount: times.length,
                separatorBuilder: (context, index) => Gap.h12,
                itemBuilder: (context, index) =>
                    CardItemSelectDeliveryTimeWidget(
                  onPressed: widget.onValueSelected,
                  deliveryTime: times[index],
                ),
              ),
              Gap.h12,
            ],
          ),
        ),
      ),
      onClosing: () {},
    );
  }
}
