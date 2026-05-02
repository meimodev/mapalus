import 'package:mapalus/app/modules/home/home/home_state.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_controller.g.dart';

@riverpod
class HomeNotifier extends _$HomeNotifier {
  @override
  Future<HomeState> build() async {
    final userRepo = ref.read(userRepoProvider);

    userRepo.userAppStream.listen((event) async {
      final user = event;
      if (user != null) {
        await userRepo.updateUserMetaData(user);
      }
      await Future.delayed(const Duration(milliseconds: 400));
      state = AsyncData(HomeState(user: user, loading: false));
    });

    return const HomeState();
  }

  void notifyUserHasChanged() async {
    state = const AsyncValue.loading();
    final userRepo = ref.read(userRepoProvider);
    final user = await userRepo.getSignedUser();
    await Future.delayed(const Duration(milliseconds: 400));
    if (user != null) {
      await userRepo.updateUserMetaData(user);
    }
    state = AsyncData(HomeState(user: user, loading: false));
  }

  void onPressedSignOut() async {
    final userRepo = ref.read(userRepoProvider);
    await userRepo.signOut();
    notifyUserHasChanged();
  }
}
