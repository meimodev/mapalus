import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_partner/app/modules/super_admin/super_admin_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'super_admin_controller.g.dart';

@riverpod
class SuperAdminController extends _$SuperAdminController {
  StreamSubscription<List<OrderApp>>? _subscription;
  List<OrderApp> _allOrders = [];

  @override
  Future<SuperAdminState> build() async {
    listenToOrders();
    return const SuperAdminState();
  }

  void listenToOrders() async {
    final orderRepo = ref.read(orderRepoProvider);

    state = AsyncValue.data(state.requireValue.copyWith(loading: true));
    final filterOrderStatus = OrderStatus.placed;
    final req = const GetOrdersRequest();

    await _subscription?.cancel();
    _subscription = orderRepo.readOrdersStream(req).listen(
      (event) {
        state = AsyncValue.data(state.requireValue.copyWith(loading: true));
        _allOrders = event;
        recalculateFilter();
        state = AsyncValue.data(state.requireValue.copyWith(loading: false));
      },
    );

    _allOrders = await orderRepo.readOrders(req);
    state = AsyncValue.data(state.requireValue.copyWith(
      loading: false,
      filterOrderStatus: filterOrderStatus,
      orders: _allOrders.where((e) => e.status == filterOrderStatus).toList(),
    ));

    ref.onDispose(() => _subscription?.cancel());
  }

  void onChangedOrderStatus(OrderStatus value) async {
    final orderRepo = ref.read(orderRepoProvider);
    _allOrders = await orderRepo.readOrders(const GetOrdersRequest());
    state = AsyncValue.data(state.requireValue.copyWith(filterOrderStatus: value));
    recalculateFilter();
  }

  void onChangedDate(DateTimeRange value) async {
    final orderRepo = ref.read(orderRepoProvider);
    _allOrders = await orderRepo.readOrders(const GetOrdersRequest());
    state = AsyncValue.data(state.requireValue.copyWith(filterDateTimeRange: value));
    recalculateFilter();
  }

  void recalculateFilter() {
    state = AsyncValue.data(state.requireValue.copyWith(loading: true));
  
    var orders = List<OrderApp>.from(_allOrders);
  
    if (state.requireValue.filterOrderStatus != null) {
      orders =
          orders.where((e) => e.status == state.requireValue.filterOrderStatus).toList();
    }
  
    if (state.requireValue.filterDateTimeRange != null) {
      orders = orders.where((e) {
        return e.createdAt
                .isAfter(state.requireValue.filterDateTimeRange!.start.toStartOfTheDay) &&
            e.createdAt.isBefore(state.requireValue.filterDateTimeRange!.end.toEndOfTheDay);
      }).toList();
    }
    state = AsyncValue.data(state.requireValue.copyWith(orders: orders, loading: false));
  }
}
