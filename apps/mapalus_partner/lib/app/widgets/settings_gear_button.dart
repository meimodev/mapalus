import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// The mode-escape affordance. A circular settings gear that routes to
/// `/settings`, where every PartnerMode can switch service (Ganti layanan) or
/// sign out. Mirrors the merchant dashboard header gear so the escape hatch is
/// identical across merchant, driver, and kurir dashboards.
///
/// CONTEXT.md "Ganti layanan (mode escape)": this affordance must be reachable
/// from every mode's dashboard, in every load/verification state — keep it
/// outside any async/`when` branch so it always renders.
class SettingsGearButton extends StatelessWidget {
  const SettingsGearButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.pushNamed('settings'),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: context.colors.surface,
          border: Border.all(color: context.colors.border),
        ),
        child: Icon(
          Icons.settings_outlined,
          size: 18,
          color: context.colors.inkHi,
        ),
      ),
    );
  }
}
