import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/dashboard_state.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dashboard_controller.g.dart';

@riverpod
class DashboardNotifier extends _$DashboardNotifier {
  StreamSubscription<Partner?>? _partnerSub;
  StreamSubscription<List<OrderApp>>? _ordersSub;

  Partner? _partner;
  List<OrderApp> _orders = [];

  @override
  Future<DashboardData> build() async {
    final partnerId = ref.watch(
      currentUserProvider.select((user) => user?.partnerId),
    );
    if (partnerId == null) throw const AppException('not_found');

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

    // Later errors are left alone: the numbers on screen stay and the streams retry.
    void onError(Object e, StackTrace st) {
      if (!completer.isCompleted) completer.completeError(e, st);
    }

    _partnerSub = repo.watchPartner(partnerId).listen((partner) {
      _partner = partner;
      partnerEmitted = true;
      tryEmit();
    }, onError: onError);

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    _ordersSub = ref
        .read(orderRepoProvider)
        .readOrdersStream(
          GetOrdersRequest(
            partnerId: partnerId,
            // Open-ended, or an app left open overnight would miss tomorrow's orders.
            dateRange: DateTimeRange(
              start: todayStart,
              end: now.add(const Duration(days: 365)),
            ),
          ),
        )
        .listen((orders) {
          _orders = orders;
          ordersEmitted = true;
          tryEmit();
        }, onError: onError);

    return completer.future;
  }

  DashboardData _buildData() {
    final today = _orders.where((o) => isToday(o.createdAt));
    final totalOrders = today
        .where(
          (o) =>
              o.status != OrderStatus.rejected &&
              o.status != OrderStatus.canceled,
        )
        .length;
    final completedOrders = today
        .where(
          (o) =>
              o.status == OrderStatus.finished ||
              o.status == OrderStatus.delivered,
        )
        .length;
    final pendingOrders = today
        .where((o) => o.status == OrderStatus.placed || isInProgress(o.status))
        .length;
    final revenue = today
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
