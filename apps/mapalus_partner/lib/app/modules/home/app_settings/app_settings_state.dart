import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'app_settings_state.freezed.dart';

@freezed
abstract class AppSettingsState with _$AppSettingsState {
  const factory AppSettingsState({
    DeliveryModifiers? deliveryModifiers,
    @Default(0) int verifiedAccountCount,
    @Default(0) int hadOrderCount,
    @Default('') String lastQuery,
    @Default(true) bool isLoading,
  }) = _AppSettingsState;
}
