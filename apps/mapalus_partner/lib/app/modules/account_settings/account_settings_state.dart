import 'package:freezed_annotation/freezed_annotation.dart';

part 'account_settings_state.freezed.dart';

@freezed
abstract class AccountSettingsState with _$AccountSettingsState {
  const factory AccountSettingsState({
    @Default('') String userName,
    @Default('') String userPhone,
    @Default(0) int orderCount,
    @Default('') String currentVersion,
  }) = _AccountSettingsState;
}
