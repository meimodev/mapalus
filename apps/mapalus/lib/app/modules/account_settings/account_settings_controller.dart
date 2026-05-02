import 'package:mapalus/app/modules/account_settings/account_settings_state.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'account_settings_controller.g.dart';

@riverpod
class AccountSettingsNotifier extends _$AccountSettingsNotifier {
  @override
  Future<AccountSettingsState> build() async {
    final appRepo = ref.read(appRepoProvider);
    final userRepo = ref.read(userRepoProvider);

    final currentVersion = await appRepo.getCurrentVersion();
    final user = await userRepo.getSignedUser();

    return AccountSettingsState(
      currentVersion: currentVersion,
      user: user,
      loading: false,
    );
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
