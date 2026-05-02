import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/dashboard_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dashboard_controller.g.dart';

@riverpod
class DashboardController extends _$DashboardController {
  @override
  Future<DashboardState> build() async {
    final partnerRepo = ref.read(partnerRepoProvider);
    final partner = await partnerRepo.getCurrentPartner();

    return DashboardState(partner: partner);
  }

  void onUpdatePartner(Partner updatedPartner) {
    state = AsyncData(state.requireValue.copyWith(partner: updatedPartner));
  }

  void onPressedSuperAdminPage() {}
}
