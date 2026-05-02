import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
import 'package:mapalus_partner/app/modules/partner_settings/partner_settings_controller.dart';
import 'package:mapalus_partner/app/widgets/card_navigation.dart';
import 'package:mapalus_partner/app/widgets/image_picker_widget.dart';
import 'package:mapalus_partner/app/widgets/location_picker_widget.dart';
import 'package:mapalus_partner/main.dart';

class PartnerSettingsScreen extends ConsumerWidget {
  const PartnerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partner = GoRouterState.of(context).extra as Partner;
    final partnerId = partner.id;
    final asyncState = ref.watch(partnerSettingsControllerProvider(partnerId));
    final state = asyncState.valueOrNull;
    final notifier = ref.read(
      partnerSettingsControllerProvider(partnerId).notifier,
    );

    return ScreenWrapper(
      padding: EdgeInsets.zero,
      child: LoadingWrapper(
        loading: state?.loading ?? true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CardNavigation(
              title:
                  'Edit Partner \n ${state?.user?.name} ${state?.user?.phone}',
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: BaseSize.w24),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Gap.h24,
                    ImagePickerWidget(
                      label: "Gambar Partner",
                      imageUrl: state?.partner.image,
                      errorText: state!.errorTextImage,
                      onChangedImage: notifier.onChangedImage,
                      cameras: cameras,
                      height: BaseSize.customHeight(250),
                    ),
                    Gap.h12,
                    InputWidget.text(
                      backgroundColor: BaseColor.white,
                      hint: "Nama",
                      label: "Nama",
                      errorText: state.errorTextName,
                      currentInputValue: state.partner.name,
                      onChanged: notifier.onChangedName,
                    ),
                    Gap.h12,
                    LocationPickerWidget(
                      label: "Lokasi",
                      hint: 'Pilih Lokasi',
                      errorText: state.errorTextLocation,
                      currentValue: state.partner.location,
                      onChanged: notifier.onChangedLocation,
                    ),
                    Gap.h12,
                    InputWidget.text(
                      backgroundColor: BaseColor.white,
                      hint: "Nama Kota",
                      label: "Nama Kota",
                      errorText: state.errorTextPlaceName,
                      currentInputValue: state.partner.location?.place,
                      onChanged: notifier.onChangedPlaceName,
                    ),
                    Gap.h24,
                    ButtonWidget(
                      text: "Simpan Data",
                      padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
                      onPressed: () => notifier.onPressedSaveButton(
                        onSuccess: (value) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Edit Partner Berhasil"),
                            ),
                          );
                          context.pop(value);
                        },
                        onNotValid: () =>
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Input belum valid"),
                              ),
                            ),
                      ),
                    ),
                    Gap.h24,
                    ButtonWidget(
                      text: "Keluar dari akun",
                      textColor: BaseColor.negative,
                      backgroundColor: BaseColor.accent,
                      padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
                      onPressed: () {
                        showSimpleConfirmationDialogWidget(
                          context: context,
                          action: "Keluar",
                          onPressedPositive: notifier.onSignOut,
                        );
                      },
                    ),
                    Gap.h24,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
