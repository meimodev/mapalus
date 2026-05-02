import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'orders_controller.g.dart';

@riverpod
class HomeOrdersController extends _$HomeOrdersController {
  StreamSubscription<List<OrderApp>>? _subscription;

  @override
  Future<HomeOrdersState> build() async {
    listenToOrders();
    return const HomeOrdersState();
  }

  void listenToOrders() async {
    final orderRepo = ref.read(orderRepoProvider);
    final partnerRepo = ref.read(partnerRepoProvider);

    final partner = await partnerRepo.getCurrentPartner();

    state = AsyncData(state.requireValue.copyWith(loading: true));
    final req = GetOrdersRequest(
      partnerId: partner!.id,
      dateRange: DateTimeRange(
        start: DateTime.now().toStartOfTheWeek,
        end: DateTime.now().toEndOfTheWeek,
      ),
    );

    await _subscription?.cancel();
    _subscription = orderRepo.readOrdersStream(req).listen((event) {
      state = AsyncData(
        state.requireValue.copyWith(loading: true, orders: event),
      );
    });

    final orders = await orderRepo.readOrders(req);
    state = AsyncData(
      state.requireValue.copyWith(orders: orders, loading: false),
    );

    ref.onDispose(() => _subscription?.cancel());
  }
}
