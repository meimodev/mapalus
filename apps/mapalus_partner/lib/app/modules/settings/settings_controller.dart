import 'dart:io';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/settings/settings_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_controller.g.dart';

@riverpod
class SettingsController extends _$SettingsController {
  @override
  Future<PartnerSettingsState> build() async {
    final cachedPartner = ref.watch(localStorageServiceProvider).readPartner();
    if (cachedPartner == null) {
      throw StateError('Partner tidak ditemukan. Silakan login kembali.');
    }

    final repo = ref.watch(partnerRepoProvider);
    final fresh = await repo.fetchPartner(cachedPartner.id);
    return PartnerSettingsState(partner: fresh ?? cachedPartner);
  }

  Future<void> save({
    required String name,
    required String openHour,
    required String closeHour,
    required String place,
  }) async {
    final current = state.value?.partner;
    if (current == null) return;

    if (name.isEmpty) {
      state = AsyncData(
        state.value!.copyWith(errorMessage: 'Nama toko tidak boleh kosong'),
      );
      return;
    }

    state = AsyncData(
      state.value!.copyWith(isSaving: true, errorMessage: null),
    );

    try {
      final repo = ref.read(partnerRepoProvider);

      final updatedLocation =
          current.location?.copyWith(place: place) ?? Location(place: place);

      final updated = current.copyWith(
        name: name,
        openHour: openHour,
        closeHour: closeHour,
        location: updatedLocation,
      );

      await repo.updatePartner(UpdatePartnerRequest(partner: updated));

      state = AsyncData(
        PartnerSettingsState(partner: updated, isSaving: false),
      );
    } catch (e) {
      state = AsyncData(
        state.value!.copyWith(isSaving: false, errorMessage: e.toString()),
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

      // Delete the previous image from Storage (non-blocking if none exists)
      if (current.image.isNotEmpty) {
        try {
          await repo.deleteImage(current.id);
        } catch (_) {
          // Old image may not exist — ignore and proceed with upload
        }
      }

      final imageUrl = await repo.uploadImage(image, current.id);

      if (imageUrl != null) {
        final updated = current.copyWith(image: imageUrl);
        await repo.updatePartner(UpdatePartnerRequest(partner: updated));
        state = AsyncData(
          state.value!.copyWith(partner: updated, isUploadingImage: false),
        );
      } else {
        state = AsyncData(state.value!.copyWith(isUploadingImage: false));
      }
    } catch (e) {
      state = AsyncData(
        state.value!.copyWith(
          isUploadingImage: false,
          errorMessage: e.toString(),
        ),
      );
    }
  }
}
