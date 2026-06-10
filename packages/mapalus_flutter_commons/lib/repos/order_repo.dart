import 'dart:async';

import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

class OrderRepo {
  final FirestoreService api;
  final LocalStorageService localStorageService;
  final ScopedLogger _log;

  final StreamController<List<ProductOrder>?> localProductOrdersStream =
      StreamController<List<ProductOrder>?>.broadcast();

  OrderRepo({
    required this.api,
    required this.localStorageService,
    required ScopedLogger logger,
  }) : _log = logger;

  void dispose() {
    localProductOrdersStream.close();
  }

  Future<OrderApp> createOrder(PostOrderRequest req) async {
    await api.createOrUpdateOrder(req);
    _log.info('createOrder', req.order.id);
    return req.order;
  }

  Future<List<OrderApp>> readOrders(GetOrdersRequest req) async {
    final res = await api.getOrders(req);
    return res.map(OrderApp.fromJson).toList();
  }

  Stream<List<OrderApp>> readOrdersStream(GetOrdersRequest req) {
    final orders = api.exposeOrders(req);
    return orders.map((event) => event.map(OrderApp.fromJson).toList());
  }

  Stream<OrderApp> readOrderDetailStream(String orderId) {
    final order = api.exposeOrderDetails(orderId);
    return order.map(OrderApp.fromJson);
  }

  Future<bool> updateOrder(UpdateOrderRequest req) async {
    return await api.createOrUpdateOrder(PostOrderRequest(order: req.orderApp));
  }

  // ── Driver-fulfilled delivery (CONTEXT.md "Pengantaran lewat kurir") ──────

  /// Claimable pool: needs-driver orders still `accepted` with no kurir.
  Stream<List<OrderApp>> readDriverPoolStream() {
    return api.exposeDriverPool().map(
      (event) => event.map(OrderApp.fromJson).toList(),
    );
  }

  /// Orders currently owned by a kurir (claimed/inTransit/delivered/finished).
  Stream<List<OrderApp>> readDriverOrdersStream(String driverId) {
    return api
        .exposeDriverOrders(driverId)
        .map((event) => event.map(OrderApp.fromJson).toList());
  }

  /// First-come claim. Stamps `driverId` + driver contact and flips
  /// `accepted → claimed`. Returns false if the race was lost.
  Future<bool> claimOrder(OrderApp order, Driver driver) {
    _log.info('claimOrder', '${order.id} by ${driver.id}');
    return api.claimOrder(order.id, {
      'driver_id': driver.id,
      'driver_name': driver.name,
      'driver_phone': driver.phone,
    });
  }

  /// Lepas (release): returns a `claimed` order to the pool. Only valid from
  /// `claimed` — `inTransit` is a point of no return.
  Future<bool> releaseOrder(OrderApp order) async {
    if (order.status != OrderStatus.claimed) {
      _log.warning('releaseOrder', 'refused: ${order.id} is ${order.status}');
      return false;
    }
    final updated = order.copyWith(
      status: OrderStatus.accepted,
      driverId: '',
      driverName: '',
      driverPhone: '',
      claimedAt: null,
      lastUpdate: DateTime.now(),
    );
    return updateOrder(UpdateOrderRequest(orderApp: updated));
  }

  /// Kurir collected the goods: `claimed → inTransit`.
  Future<bool> markInTransit(OrderApp order) async {
    final updated = order.copyWith(
      status: OrderStatus.inTransit,
      pickedUpAt: DateTime.now(),
      lastUpdate: DateTime.now(),
    );
    return updateOrder(UpdateOrderRequest(orderApp: updated));
  }

  /// Kurir dropped off: `inTransit → delivered`. The kurir is the actor for
  /// `delivered` on a driver-fulfilled order.
  Future<bool> markDelivered(OrderApp order) async {
    final updated = order.copyWith(
      status: OrderStatus.delivered,
      deliveredAt: DateTime.now(),
      lastUpdate: DateTime.now(),
    );
    return updateOrder(UpdateOrderRequest(orderApp: updated));
  }

  Stream<List<ProductOrder>?> exposeLocalProductOrders() {
    return localProductOrdersStream.stream;
  }

  Future<List<ProductOrder>> readLocalProductOrders() {
    return localStorageService.readProductOrders();
  }

  void updateLocalProductOrders(List<ProductOrder> productOrders) async {
    await localStorageService.saveProductOrders(productOrders);
    localProductOrdersStream.add(productOrders);
  }

  Future<String> readLocalNote() async {
    return localStorageService.readNote();
  }

  void updateLocalNote(String note) {
    return localStorageService.saveNote(note);
  }

  double calculateDeliveryFee(
    double distance,
    DeliveryModifiers modifiers,
    double weight,
  ) {
    final fee = modifiers.feeFor(distanceKm: distance, weightGram: weight);
    _log.debug(
      'calculateDeliveryFee',
      'distance $distance Km, weight $weight g, modifiers $modifiers => $fee',
    );
    return fee;
  }

  void clearLocalNote() {
    localStorageService.deleteNote();
  }

  void clearLocalProductOrders() {
    localStorageService.deleteProductOrders();
  }
}
