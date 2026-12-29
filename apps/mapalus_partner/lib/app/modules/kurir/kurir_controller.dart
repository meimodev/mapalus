import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'kurir_controller.g.dart';

/// A kurir's [Driver] id is their own user id. One account can be both merchant and kurir; see
/// CONTEXT.md "Dual identity".
final _userIdProvider = currentUserProvider.select((user) => user?.id);

// The live streams retry by themselves. Opening the pool a second time would disconnect the first.
Duration? _noRetry(int retryCount, Object error) => null;

/// The current account's Driver record (null until they register). Drives the
/// kurir dashboard's verify-gate.
@Riverpod(retry: _noRetry)
Stream<Driver?> currentDriver(Ref ref) {
  final id = ref.watch(_userIdProvider);
  if (id == null) return Stream.value(null);
  return ref.watch(driverRepoProvider).watchDriver(id);
}

/// The open tab of the kurir's home, the Dashboard first.
@riverpod
class KurirTab extends _$KurirTab {
  @override
  int build() => 0;

  void open(int tab) => state = tab;
}

/// The claim pool: needs-driver orders still `accepted` with no kurir.
@Riverpod(retry: _noRetry)
Stream<List<PoolOrder>> kurirPool(Ref ref) {
  return ref.watch(orderRepoProvider).readDriverPoolStream();
}

/// What this kurir has to bring, and what they delivered today.
@Riverpod(retry: _noRetry)
Stream<List<OrderApp>> kurirOrders(Ref ref) {
  final id = ref.watch(_userIdProvider);
  if (id == null) return Stream.value(const []);
  return ref.watch(orderRepoProvider).readDriverOrdersStream(id);
}

/// The trips that are over, a part at a time. Every change to the kurir's orders loads it again.
@riverpod
Future<({CourierHistory history, bool more})> kurirHistory(Ref ref) async {
  final rows = ref.watch(listWindowProvider(kurirHistoryList)).rows;
  final repo = ref.watch(orderRepoProvider);
  await ref.watch(kurirOrdersProvider.future);
  final history = await repo.readCourierHistory(limit: rows + 1);
  return (history: history, more: history.trips.length > rows);
}

const kurirHistoryList = 'kurir-history';

/// Where the kurir collects the order. Null once the shop is switched off.
@riverpod
Future<Partner?> kurirShop(Ref ref, String partnerId) =>
    ref.watch(partnerRepoProvider).fetchPartner(partnerId);

/// Whether [balance] pays for claiming [order]. The database has the last word.
bool covers(double balance, PoolOrder order) =>
    order.amount <= 0 || order.amount <= balance;

/// Brought to the customer, whether or not they confirmed it.
bool isDelivered(OrderApp order) =>
    order.status == OrderStatus.delivered ||
    order.status == OrderStatus.finished;

/// When the trip was over.
DateTime deliveredTime(OrderApp order) => order.deliveredAt ?? order.lastUpdate;

/// The kurir keeps the whole ongkir (CONTEXT.md "Pendapatan kurir"). Riwayat has its sums from the
/// database, which counts the same way.
double earningsOf(Iterable<OrderApp> delivered) =>
    delivered.fold(0, (sum, order) => sum + order.deliveryFee);

/// [trips], newest first, under the day each was over.
List<({DateTime day, List<OrderApp> trips})> tripsByDay(List<OrderApp> trips) {
  final days = <DateTime, List<OrderApp>>{};
  for (final order in trips) {
    final day = DateUtils.dateOnly(deliveredTime(order).toLocal());
    (days[day] ??= []).add(order);
  }
  return [
    for (final MapEntry(:key, :value) in days.entries) (day: key, trips: value),
  ];
}
