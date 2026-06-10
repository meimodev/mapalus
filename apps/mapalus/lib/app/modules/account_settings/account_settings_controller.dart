import 'package:mapalus/app/modules/account_settings/account_settings_state.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'account_settings_controller.g.dart';

@riverpod
class AccountSettingsNotifier extends _$AccountSettingsNotifier {
  @override
  Future<AccountSettingsState> build() async {
    // User display is read reactively from currentUserProvider by the screens;
    // this notifier owns only the app-version row. See ADR-0004.
    final appRepo = ref.read(appRepoProvider);
    final currentVersion = await appRepo.getCurrentVersion();

    return AccountSettingsState(currentVersion: currentVersion);
  }

  void onPressedSignOut() async {
    final userRepo = ref.read(userRepoProvider);
    await userRepo.signOut();
  }

  void onPressedDeleteAccount(String phone) async {
    final userRepo = ref.read(userRepoProvider);
    try {
      final isDeleted = await userRepo.deleteUser(phone);
      if (!isDeleted) return;
      await userRepo.signOut();
    } catch (e) {
      final isNeedReSign = e.toString().contains('sign to confirm');
      if (isNeedReSign) {
        await userRepo.signOut();
      }
    }
  }
}
