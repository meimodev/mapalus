import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'account_settings_state.freezed.dart';

@freezed
abstract class AccountSettingsState with _$AccountSettingsState {
  const factory AccountSettingsState({
    @Default('') String currentVersion,
    UserApp? user,
    @Default(true) bool loading,
  }) = _AccountSettingsState;
}
