import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'settings_state.freezed.dart';

@freezed
abstract class PartnerSettingsState with _$PartnerSettingsState {
  const factory PartnerSettingsState({
    Partner? partner,
    @Default(false) bool isSaving,
    @Default(false) bool isUploadingImage,
    String? errorMessage,
  }) = _PartnerSettingsState;
}
