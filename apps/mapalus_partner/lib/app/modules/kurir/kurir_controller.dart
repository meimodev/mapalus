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

/// The claim pool: needs-driver orders still `accepted` with no kurir.
@Riverpod(retry: _noRetry)
Stream<List<PoolOrder>> kurirPool(Ref ref) {
  return ref.watch(orderRepoProvider).readDriverPoolStream();
}

/// Orders this kurir currently owns or has completed.
@Riverpod(retry: _noRetry)
Stream<List<OrderApp>> kurirOrders(Ref ref) {
  final id = ref.watch(_userIdProvider);
  if (id == null) return Stream.value(const []);
  return ref.watch(orderRepoProvider).readDriverOrdersStream(id);
}

/// Where the kurir collects the order. Null once the shop is switched off.
@riverpod
Future<Partner?> kurirShop(Ref ref, String partnerId) =>
    ref.watch(partnerRepoProvider).fetchPartner(partnerId);
