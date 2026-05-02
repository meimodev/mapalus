import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'partner_settings_state.freezed.dart';

@freezed
abstract class PartnerSettingsState with _$PartnerSettingsState {
  const factory PartnerSettingsState({
    required Partner partner,
    @Default(true) bool loading,
    UserApp? user,
    @Default('') String errorTextImage,
    @Default('') String errorTextName,
    @Default('') String errorTextLocation,
    @Default('') String errorTextPlaceName,
  }) = _PartnerSettingsState;
}
