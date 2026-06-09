import 'dart:async';

import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';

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
