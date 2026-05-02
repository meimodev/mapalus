import 'dart:developer';
import 'dart:io';

import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_partner/app/modules/partner_settings/partner_settings_state.dart';
import 'package:mapalus_partner/shared/app_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'partner_settings_controller.g.dart';

@riverpod
class PartnerSettingsController extends _$PartnerSettingsController {
  @override
  Future<PartnerSettingsState> build(String partnerId) async {
    final partnerRepo = ref.read(partnerRepoProvider);
    final userRepo = ref.read(userRepoProvider);

    final partner = await partnerRepo.getPartners(GetPartnerRequest(partnerId: partnerId));
    if (partner == null) {
      throw Exception(
        "partner_settings_controller.dart need a valid partnerId",
      );
    }

    final user = await userRepo.getSignedUser();

    return PartnerSettingsState(partner: partner, user: user, loading: false);
  }

  Future<void> onPressedSaveButton({
    required void Function(Partner updatedPartner) onSuccess,
    required void Function() onNotValid,
  }) async {
    final partnerRepo = ref.read(partnerRepoProvider);

    state = AsyncData(state.requireValue.copyWith(loading: true));
    clearErrors();

    await Future.delayed(const Duration(milliseconds: 400));

    final errorTextImage = Validator(
      value: state.requireValue.partner.image,
      name: "Gambar",
    ).notEmptyOrZero().validate();

    final errorTextName = Validator(
      value: state.requireValue.partner.name,
      name: "Nama Toko",
    ).notEmptyOrZero().notMoreThan(100).validate();

    final errorTextLocation = Validator(
      value: state.requireValue.partner.location != null ? "Location" : "",
      name: "Lokasi",
    ).notEmptyOrZero().validate();

    final errorTextPlaceName = Validator(
      value: state.requireValue.partner.location?.place ?? "",
      name: "Nama Kota",
    ).notEmptyOrZero().notMoreThan(100).validate();

    final error = Validator.errorCount != 0;

    state = AsyncData(state.requireValue.copyWith(
      errorTextImage: errorTextImage,
      errorTextName: errorTextName,
      errorTextLocation: errorTextLocation,
      errorTextPlaceName: errorTextPlaceName,
    ));

    if (error) {
      onNotValid();
      state = AsyncData(state.requireValue.copyWith(loading: false));
      return;
    }

    var partner = state.requireValue.partner;
    final imageUrl = partner.image.contains("http");
    if (!imageUrl) {
      final url = await uploadImage(partnerRepo);
      partner = partner.copyWith(image: url);
    }
    await partnerRepo.updatePartner(
      UpdatePartnerRequest(
        partner: partner.copyWith(
          lastActiveTimeStamp: DateTime.now(),
        ),
      ),
    );

    state = AsyncData(state.requireValue.copyWith(partner: partner, loading: false));
    onSuccess(partner);
  }

  Future<String> uploadImage(PartnerRepo partnerRepo) async {
    final imageUrl = await partnerRepo.uploadImage(
      File(state.requireValue.partner.image),
      state.requireValue.partner.id,
    );
    if (imageUrl == null) {
      log('Failed to upload partner image', name: 'PartnerSettingsController');
    }
    return imageUrl!;
  }

  void clearErrors() {
    Validator.resetErrorCounter();

    state = AsyncData(state.requireValue.copyWith(
      errorTextName: '',
      errorTextImage: '',
      errorTextLocation: '',
      errorTextPlaceName: '',
    ));
  }

  void onChangedImage(File image) {
    state = AsyncData(state.requireValue.copyWith(
      partner: state.requireValue.partner.copyWith(image: image.path),
    ));
  }

  void onChangedName(String value) {
    state = AsyncData(state.requireValue.copyWith(
      partner: state.requireValue.partner.copyWith(name: value),
    ));
  }

  void onChangedLocation(double latitude, double longitude) {
    state = AsyncData(state.requireValue.copyWith(
      partner: state.requireValue.partner.copyWith(
        location: state.requireValue.partner.location!.copyWith(
          latitude: latitude,
          longitude: longitude,
        ),
      ),
    ));
  }

  void onChangedPlaceName(String value) {
    state = AsyncData(state.requireValue.copyWith(
      partner: state.requireValue.partner.copyWith(
        location: state.requireValue.partner.location!.copyWith(
          place: value,
        ),
      ),
    ));
  }

  void onSignOut() async {
    final userRepo = ref.read(userRepoProvider);
    await userRepo.signOut();
    ref.read(appRouterProvider).go('/');
  }
}
