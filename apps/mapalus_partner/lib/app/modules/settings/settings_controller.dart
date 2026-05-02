import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_partner/app/modules/settings/settings_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_controller.g.dart';

@riverpod
class SettingsController extends _$SettingsController {
  @override
  Future<SettingsState> build() async {
    final appRepo = ref.read(appRepoProvider);
    final currentVersion = await appRepo.getCurrentVersion();

    return SettingsState(currentVersion: currentVersion);
  }
}
