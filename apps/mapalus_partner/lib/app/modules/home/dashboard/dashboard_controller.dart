import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/dashboard_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dashboard_controller.g.dart';

@riverpod
class DashboardNotifier extends _$DashboardNotifier {
  StreamSubscription<Partner?>? _partnerSub;
  StreamSubscription<List<OrderApp>>? _ordersSub;

  Partner? _partner;
  List<OrderApp> _todayOrders = [];

  @override
  Future<DashboardData> build() async {
    final cachedPartner = ref.watch(localStorageServiceProvider).readPartner();
    final partnerId = cachedPartner?.id;
    if (partnerId == null) {
      throw Exception('Partner not found');
    }

    final repo = ref.watch(partnerRepoProvider);

    ref.onDispose(() {
      _partnerSub?.cancel();
      _ordersSub?.cancel();
    });

    final completer = Completer<DashboardData>();
    var partnerEmitted = false;
    var ordersEmitted = false;

    void tryEmit() {
      if (completer.isCompleted) {
        state = AsyncData(_buildData());
      } else if (partnerEmitted && ordersEmitted) {
        completer.complete(_buildData());
      }
    }

    _partnerSub = repo.watchPartner(partnerId).listen((partner) {
      _partner = partner;
      partnerEmitted = true;
      tryEmit();
    });

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    _ordersSub = ref
        .read(orderRepoProvider)
        .readOrdersStream(
          GetOrdersRequest(
            partnerId: partnerId,
            dateRange: DateTimeRange(start: todayStart, end: todayEnd),
          ),
        )
        .listen((orders) {
          _todayOrders = orders;
          ordersEmitted = true;
          tryEmit();
        });

    return completer.future;
  }

  DashboardData _buildData() {
    final totalOrders = _todayOrders
        .where(
          (o) =>
              o.status != OrderStatus.rejected &&
              o.status != OrderStatus.canceled,
        )
        .length;
    final completedOrders = _todayOrders
        .where(
          (o) =>
              o.status == OrderStatus.finished ||
              o.status == OrderStatus.delivered,
        )
        .length;
    final pendingOrders = _todayOrders
        .where(
          (o) =>
              o.status == OrderStatus.placed ||
              o.status == OrderStatus.accepted,
        )
        .length;
    final revenue = _todayOrders
        .where(
          (o) =>
              o.status == OrderStatus.finished ||
              o.status == OrderStatus.delivered,
        )
        .fold<double>(0, (total, o) => total + o.totalAmount);

    return DashboardData(
      partner: _partner,
      totalOrders: totalOrders,
      completedOrders: completedOrders,
      pendingOrders: pendingOrders,
      revenue: revenue,
    );
  }
}
