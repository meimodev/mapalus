import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/widgets/widgets.dart';
import 'package:mapalus_partner/app/modules/modules.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(dashboardControllerProvider);
    final state = asyncState.valueOrNull;

    return ScreenWrapper(
      padding: EdgeInsets.symmetric(
        horizontal: BaseSize.w24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h24,
          Text(
            'Dashboard',
            textAlign: TextAlign.start,
            style: BaseTypography.displayLarge.toBold.toPrimary,
          ),
          Gap.h12,
          CardPartnerInfoWidget(
            partner: state?.partner,
            onPressed: () async {
              final partner = state?.partner;
              if (partner == null) return;
              final updatedPartner =
                  await context.pushNamed<Partner>(
                'partner-settings',
                extra: partner,
              );
              if (updatedPartner != null) {
                ref
                    .read(dashboardControllerProvider.notifier)
                    .onUpdatePartner(updatedPartner);
              }
            },
          ),
          Gap.h12,
          ButtonWidget(
            backgroundColor: BaseColor.black,
            textStyle: BaseTypography.button.bold.toPrimary,
            textColor: BaseColor.negative,
            icon: Icons.warning,
            text: "Super Admin Page",
            onPressed: () => context.pushNamed('super-admin'),
          ),
        ],
      ),
    );
  }
}
