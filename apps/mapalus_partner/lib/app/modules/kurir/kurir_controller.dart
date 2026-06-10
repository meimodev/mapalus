import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'kurir_controller.g.dart';

/// The signed account's id — used as the Driver doc id. A kurir account is the
/// same Firebase identity as a merchant; the two roles are distinguished by
/// which doc (Partner vs Driver) exists. See CONTEXT.md "Dual identity".
String? currentAccountId() => FirebaseAuth.instance.currentUser?.uid;

/// The current account's Driver record (null until they register). Drives the
/// kurir dashboard's verify-gate.
@riverpod
Stream<Driver?> currentDriver(Ref ref) {
  final id = currentAccountId();
  if (id == null) return Stream.value(null);
  return ref.watch(driverRepoProvider).watchDriver(id);
}

/// The claim pool: needs-driver orders still `accepted` with no kurir.
@riverpod
Stream<List<OrderApp>> kurirPool(Ref ref) {
  return ref.watch(orderRepoProvider).readDriverPoolStream();
}

/// Orders this kurir currently owns or has completed.
@riverpod
Stream<List<OrderApp>> kurirOrders(Ref ref) {
  final id = currentAccountId();
  if (id == null) return Stream.value(const []);
  return ref.watch(orderRepoProvider).readDriverOrdersStream(id);
}

@riverpod
class KurirActions extends _$KurirActions {
  @override
  void build() {}

  OrderRepo get _orders => ref.read(orderRepoProvider);
  DriverRepo get _drivers => ref.read(driverRepoProvider);

  /// Self-serve registration — creates a `pending` Driver keyed by the account
  /// id. Approval is an admin act.
  Future<void> register({
    required String name,
    required String phone,
    required String vehicle,
    required String plate,
  }) async {
    final id = currentAccountId();
    if (id == null) return;
    await _drivers.register(
      Driver(
        id: id,
        name: name,
        phone: phone,
        vehicle: vehicle,
        plate: plate,
        createdAt: DateTime.now(),
      ),
    );
  }

  /// First-come claim. Returns false if the race was lost.
  Future<bool> claim(OrderApp order) async {
    final driver = await ref
        .read(driverRepoProvider)
        .getDriver(currentAccountId() ?? '');
    if (driver == null || !driver.status.canClaim) return false;
    return _orders.claimOrder(order, driver);
  }

  Future<bool> release(OrderApp order) => _orders.releaseOrder(order);

  Future<bool> markInTransit(OrderApp order) => _orders.markInTransit(order);

  Future<bool> markDelivered(OrderApp order) => _orders.markDelivered(order);
}
