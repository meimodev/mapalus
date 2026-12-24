import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/settings/settings_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_controller.g.dart';

@riverpod
class SettingsController extends _$SettingsController {
  @override
  Future<PartnerSettingsState> build() async {
    final partnerId = ref.watch(
      currentUserProvider.select((user) => user?.partnerId),
    );
    final partner = await ref
        .watch(partnerRepoProvider)
        .fetchPartner(partnerId ?? '');
    if (partner == null) throw const AppException('not_found');
    return PartnerSettingsState(partner: partner);
  }

  Future<void> save({
    required String name,
    required String openHour,
    required String closeHour,
    required String place,
    required double latitude,
    required double longitude,
  }) async {
    final current = state.value?.partner;
    if (current == null) return;

    if (name.isEmpty) {
      state = AsyncData(
        state.value!.copyWith(errorMessage: 'Nama toko tidak boleh kosong'),
      );
      return;
    }

    // The map point (ongkir origin) is required; (0,0) is the "Belum diatur"
    // sentinel. See docs/adr/0010-partner-map-point-ongkir-origin.md.
    if (latitude == 0 && longitude == 0) {
      state = AsyncData(
        state.value!.copyWith(
          errorMessage: 'Atur titik lokasi toko di peta terlebih dahulu',
        ),
      );
      return;
    }

    state = AsyncData(
      state.value!.copyWith(isSaving: true, errorMessage: null),
    );

    try {
      final repo = ref.read(partnerRepoProvider);

      final updatedLocation =
          current.location?.copyWith(
            place: place,
            latitude: latitude,
            longitude: longitude,
          ) ??
          Location(place: place, latitude: latitude, longitude: longitude);

      final updated = current.copyWith(
        name: name,
        openHour: openHour,
        closeHour: closeHour,
        location: updatedLocation,
      );

      await repo.updatePartner(UpdatePartnerRequest(partner: updated));
      if (!ref.mounted) return;

      state = AsyncData(
        PartnerSettingsState(partner: updated, isSaving: false),
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = AsyncData(
        state.value!.copyWith(
          isSaving: false,
          errorMessage: AppException.messageOf(e),
        ),
      );
    }
  }

  Future<void> uploadImage(File image) async {
    final current = state.value?.partner;
    if (current == null) return;

    state = AsyncData(
      state.value!.copyWith(isUploadingImage: true, errorMessage: null),
    );

    try {
      final repo = ref.read(partnerRepoProvider);
      final imageUrl = await repo.uploadImage(image, current.id);

      final updated = current.copyWith(image: imageUrl);
      await repo.updatePartner(UpdatePartnerRequest(partner: updated));
      if (!ref.mounted) return;
      state = AsyncData(
        state.value!.copyWith(partner: updated, isUploadingImage: false),
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = AsyncData(
        state.value!.copyWith(
          isUploadingImage: false,
          errorMessage: AppException.messageOf(e),
        ),
      );
    }
  }
}
