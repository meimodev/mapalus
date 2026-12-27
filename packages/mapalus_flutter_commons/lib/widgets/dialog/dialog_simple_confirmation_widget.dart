import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

Future<bool?> showSimpleConfirmationDialogWidget({
  required BuildContext context,
  required String action,
  VoidCallback? onPressedPositive,
}) async {
  return await showDialogCustomWidget(
    context: context,
    title: "Perhatian !!!",
    scrollControlled: true,
    content: _DialogSimpleConfirmationWidget(
      action: action,
      onPressedPositive: () {
        Navigator.pop(context, true);
        onPressedPositive?.call();
      },
    ),
  );
}

class _DialogSimpleConfirmationWidget extends StatelessWidget {
  const _DialogSimpleConfirmationWidget({
    required this.action,
    required this.onPressedPositive,
  });

  final String action;
  final VoidCallback onPressedPositive;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.warning_amber_rounded, color: context.colors.danger),
            Gap.w4,
            Text(
              "Lanjut untuk $action ?",
              textAlign: TextAlign.center,
              style: context.text.body,
            ),
          ],
        ),
        Gap.h24,
        ButtonWidget(
          text: "Lanjut",
          padding: EdgeInsets.symmetric(vertical: BaseSize.h8),
          backgroundColor: context.colors.brand,
          textColor: context.colors.onBrand,
          onPressed: onPressedPositive,
        ),
        Gap.h24,
      ],
    );
  }
}
