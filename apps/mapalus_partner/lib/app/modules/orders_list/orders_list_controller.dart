import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_partner/app/modules/orders_list/orders_list_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'orders_list_controller.g.dart';

@riverpod
class OrdersListController extends _$OrdersListController {
  @override
  Future<OrdersListState> build() async {
    final orderRepo = ref.read(orderRepoProvider);
    final partnerRepo = ref.read(partnerRepoProvider);

    final partner = await partnerRepo.getCurrentPartner();

    final req = GetOrdersRequest(
      partnerId: partner!.id,
      dateRange: DateTimeRange(
        start: DateTime.now().toStartOfTheYear,
        end: DateTime.now(),
      ),
    );

    final orders = await orderRepo.readOrders(req);

    return OrdersListState(orders: orders, loading: false);
  }

  void onChangedFilterDate(DateTimeRange result) async {
    final orderRepo = ref.read(orderRepoProvider);
    final partnerRepo = ref.read(partnerRepoProvider);

    final partner = await partnerRepo.getCurrentPartner();

    state = AsyncData(state.requireValue.copyWith(loading: true));
    final orders = await orderRepo.readOrders(
      GetOrdersRequest(
        partnerId: partner!.id,
        dateRange: result,
      ),
    );
    state = AsyncData(state.requireValue.copyWith(orders: orders, loading: false));
  }
}
