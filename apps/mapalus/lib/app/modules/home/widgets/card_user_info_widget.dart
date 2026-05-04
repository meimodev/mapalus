import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

/// User info card — updated for new design system
class CardUserInfoWidget extends StatelessWidget {
  const CardUserInfoWidget({
    super.key,
    required this.onPressed,
    this.user,
  });

  final VoidCallback onPressed;
  final UserApp? user;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BaseColor.surface,
      clipBehavior: Clip.hardEdge,
      borderRadius: BorderRadius.circular(BaseSize.radiusMd),
      child: InkWell(
        onTap: onPressed,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: BaseSize.w12,
            vertical: BaseSize.h12,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: BaseColor.border),
            borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          ),
          child: _content(context),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    if (user == null) {
      return Row(
        mainAxisSize: MainAxisSize.max,
        children: [
          Expanded(
            child: Text(
              "Klik disini untuk masuk ke akun",
              style: BaseTypography.body.toAccent,
              textAlign: TextAlign.center,
            ),
          ),
          Gap.w12,
          Icon(
            Icons.login_rounded,
            size: BaseSize.customRadius(24),
            color: BaseColor.accent,
          ),
        ],
      );
    }
    return Row(
      children: [
        Container(
          width: BaseSize.customRadius(40),
          height: BaseSize.customRadius(40),
          clipBehavior: Clip.hardEdge,
          decoration: const BoxDecoration(
            color: BaseColor.accentSubtle,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              user!.name.toInitials,
              style: BaseTypography.bodyMedium.toAccent.bold,
            ),
          ),
        ),
        Gap.w12,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                user!.name,
                style: BaseTypography.bodyMedium.bold,
              ),
              Text(
                user!.phone,
                style: BaseTypography.small,
              ),
            ],
          ),
        ),
        Gap.w12,
        Icon(
          Icons.logout_rounded,
          size: BaseSize.customRadius(24),
          color: BaseColor.danger,
        ),
      ],
    );
  }
}
