import 'package:flutter/widgets.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_partner/app/modules/home/app_settings/app_settings_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_settings_controller.g.dart';

@riverpod
class AppSettingsController extends _$AppSettingsController {
  final tecDistancePrice = TextEditingController();
  final tecDistanceUnit = TextEditingController();
  final tecWeightPrice = TextEditingController();
  final tecWeightUnit = TextEditingController();

  @override
  Future<AppSettingsState> build() async {
    await _loadDelivery();
    await _loadAccountInfo();

    return const AppSettingsState(isLoading: false);
  }

  void onPressedSaveSettings() async {
    final partnerRepo = ref.read(partnerRepoProvider);

    state = AsyncData(state.requireValue.copyWith(isLoading: true));
    final delivery = DeliveryModifiers(
      distancePrice: double.parse(tecDistancePrice.text.trim()),
      distanceUnit: double.parse(tecDistanceUnit.text.trim()),
      weightPrice: double.parse(tecWeightPrice.text.trim()),
      weightUnit: double.parse(tecWeightUnit.text.trim()),
    );

    await partnerRepo.setDeliveryModifiers(delivery);
    await Future.delayed(const Duration(seconds: 2));
    state = AsyncData(state.requireValue.copyWith(isLoading: false));
  }

  void onRefreshAccountInfo() async {
    state = AsyncData(state.requireValue.copyWith(isLoading: true));
    await _loadAccountInfo();
    state = AsyncData(state.requireValue.copyWith(isLoading: false));
  }

  Future<void> _loadDelivery() async {
    final partnerRepo = ref.read(partnerRepoProvider);
    final deliveryModifiers = await partnerRepo.getDeliveryModifiers();
    state = AsyncData(state.requireValue.copyWith(deliveryModifiers: deliveryModifiers));
  }

  Future<void> _loadAccountInfo() async {
    // UsersInfo usersInfo = await partnerRepo.getUsersInfo();
    //
    // final lastQuery =
    //     Jiffy(usersInfo.lastQuery, Values.formatRawDate).endOf(Units.DAY);
    // final lastQueryExpiration = lastQuery.clone().add(days: 1).endOf(Units.DAY);
    //
    // if (Jiffy().isAfter(lastQueryExpiration)) {
    //   dev.log("FRESH QUERY");
    //   usersInfo = await partnerRepo.queryUsersInfo(
    //       Jiffy().endOf(Units.DAY).format(Values.formatRawDate));
    // }
    //
    // this.lastQuery = usersInfo.lastQuery;
    // verifiedAccountCount = usersInfo.verifiedAccountCount;
    // hadOrderCount = usersInfo.hadOrderCount;
  }
}
