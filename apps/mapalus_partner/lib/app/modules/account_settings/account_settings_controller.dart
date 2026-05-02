import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_partner/app/modules/account_settings/account_settings_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'account_settings_controller.g.dart';

@riverpod
class AccountSettingsController extends _$AccountSettingsController {
  @override
  Future<AccountSettingsState> build() async {
    final appRepo = ref.read(appRepoProvider);
    final currentVersion = await appRepo.getCurrentVersion();

    return AccountSettingsState(currentVersion: currentVersion);
  }

  void onPressedEditAccountInfo() {}

  void onPressedOrders() {}

  void onPressedSignOut() async {
    final userRepo = ref.read(userRepoProvider);
    await userRepo.signOut();
  }

  void onPressedSignIn() {}

  Future<void> initVersion() async {
    final appRepo = ref.read(appRepoProvider);
    final currentVersion = await appRepo.getCurrentVersion();
    state = AsyncData(state.requireValue.copyWith(currentVersion: currentVersion));
  }
}
