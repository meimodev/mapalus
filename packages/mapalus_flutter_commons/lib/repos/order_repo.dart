import 'dart:async';

import 'package:flutter/material.dart' show DateTimeRange, DateUtils;
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

/// A courier's trips that are over, the last one first, and what they earned: all of them together, and
/// each local day in [trips]. The sums count trips that are not loaded.
typedef CourierHistory = ({
  double earned,
  int delivered,
  Map<DateTime, double> days,
  List<OrderApp> trips,
});

/// Every order step is one database function that checks who may take it and in which state, and
/// throws `order_not_available` otherwise. Each returns the order as it now is, except [releaseOrder].
class OrderRepo {
  OrderRepo({required this.db, required this.localStorageService});

  final SupabaseService db;
  final LocalStorageService localStorageService;

  final StreamController<List<ProductOrder>?> localProductOrdersStream =
      StreamController<List<ProductOrder>?>.broadcast();

  void dispose() {
    localProductOrdersStream.close();
  }

  /// The database recalculates every price and throws `price_changed` if [OrderApp.totalAmount] is
  /// out of date. Retry with the same order id: it can never order twice. An id that was already sent
  /// returns that first order, which may differ from this one: see [XOrderApp.sameContentsAs].
  Future<OrderApp> createOrder(PostOrderRequest req) {
    final order = req.order;
    final delivery = order.delivery;
    return _step('place_order', order.id, {
      'p_items': [
        for (final item in order.products)
          {'product_id': item.product.id, 'quantity': item.quantity},
      ],
      'p_destination': delivery?.destination.toJson(),
      'p_slot': delivery?.selectedTime.name.name,
      'p_payment_method': order.payment.toJson()['method'],
      'p_total': order.totalAmount,
      'p_voucher_code': order.voucher?.code,
      'p_note': order.note,
    });
  }

  Future<List<OrderApp>> readOrders(GetOrdersRequest req) => _orders(
    {
      'consumer_id': ?req.userApp?.id,
      'partner_id': ?req.partnerId,
      'driver_id': ?req.driverId,
    },
    createdIn: req.dateRange,
    statuses: req.statuses,
    limit: req.limit,
  );

  Stream<List<OrderApp>> readOrdersStream(GetOrdersRequest req) => db.watch(
    'orders',
    () => readOrders(req),
    where: switch (req) {
      GetOrdersRequest(:final partnerId?) => ('partner_id', partnerId),
      GetOrdersRequest(:final userApp?) => ('consumer_id', userApp.id),
      _ => null,
    },
  );

  /// A customer's orders, newest first: every open one, and the newest [past] of those that ended.
  Stream<List<OrderApp>> readCustomerOrdersStream(
    String userId, {
    required int past,
  }) => db.watch('orders', () async {
    final mine = {'consumer_id': userId};
    return _merged(
      await Future.wait([
        _orders(mine, statuses: _open),
        _orders(mine, statuses: _ended, limit: past),
      ]),
    );
  }, where: ('consumer_id', userId));

  /// A shop's orders of today, and older ones of the last 30 days that are still open, newest first.
  Stream<List<OrderApp>> readShopQueueStream(String partnerId) =>
      db.watch('orders', () async {
        final shop = {'partner_id': partnerId};
        final today = DateUtils.dateOnly(DateTime.now());
        final monthAgo = DateUtils.addDaysToDate(today, -30);
        return _merged(
          await Future.wait([
            _orders(shop, statuses: _open, since: ('created_at', monthAgo)),
            _orders(shop, since: ('created_at', today)),
          ]),
        );
      }, where: ('partner_id', partnerId));

  static final _open = {
    for (final status in OrderStatus.values)
      if (status.isActive) status,
  };
  static final _ended = OrderStatus.values.toSet().difference(_open);

  /// Two queries about the same orders. One that moved on in between may be in both.
  static List<OrderApp> _merged(List<List<OrderApp>> parts) => {
    for (final order in parts.expand((part) => part)) order.id: order,
  }.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Stream<OrderApp> readOrderDetailStream(String orderId) =>
      db.watch('orders', () async {
        final row = await db.selectById('orders', orderId);
        if (row == null) throw const AppException('not_found');
        return OrderApp.fromJson(row);
      }, where: ('id', orderId));

  // ── Merchant ───────────────────────────────────────────────────────────────

  /// Accepts and asks for a kurir: a shop never delivers (ADR-0013). Without [readyMinutes] it is the
  /// shop's last answer.
  Future<OrderApp> acceptOrder(String id, {int? readyMinutes}) => _step(
    'accept_order',
    id,
    {'p_fulfillment': 'NEEDS_DRIVER', 'p_ready_minutes': readyMinutes},
  );

  Future<OrderApp> rejectOrder(String id, String reason) =>
      _step('reject_order', id, {'p_reason': reason});

  /// Batalkan: only for an accepted order that is still waiting for a kurir.
  Future<OrderApp> cancelOrder(String id, [String reason = '']) =>
      _step('cancel_order', id, {'p_reason': reason});

  // ── Consumer ───────────────────────────────────────────────────────────────

  /// Batalkan: only until the merchant accepts.
  Future<OrderApp> cancelMyOrder(String id) => _step('cancel_my_order', id);

  /// Finishes the order. [productRates] has 1 to 5 stars by product id, for at least one product.
  /// Leave [driverRate] at 0 when there was no kurir.
  Future<OrderApp> rateOrder(
    String id, {
    required Map<String, int> productRates,
    double driverRate = 0,
    List<String> tags = const [],
    String message = '',
  }) => _step('rate_order', id, {
    'p_product_rates': productRates,
    'p_driver_rate': driverRate,
    'p_tags': tags,
    'p_message': message,
  });

  // ── Kurir (CONTEXT.md "Pengantaran lewat kurir") ──────

  /// Claimable pool: needs-driver orders still `accepted` with no kurir. Only the database function
  /// can read them, and it leaves out the customer. The full order is readable after [claimOrder].
  Stream<List<PoolOrder>> readDriverPoolStream() =>
      db.watchPings('kurir-pool', readDriverPool);

  Future<List<PoolOrder>> readDriverPool() async {
    final rows = await db.rpc('courier_pool') as List;
    return [for (final row in rows) PoolOrder.fromJson(row)];
  }

  /// What a kurir has to bring, and what they delivered today. The rest is in [readCourierHistory].
  Stream<List<OrderApp>> readDriverOrdersStream(String driverId) =>
      db.watchPings('kurir:$driverId', () async {
        final mine = {'driver_id': driverId};
        final today = DateUtils.dateOnly(DateTime.now());
        return _merged(
          await Future.wait([
            _orders(
              mine,
              statuses: {OrderStatus.claimed, OrderStatus.inTransit},
            ),
            _orders(
              mine,
              statuses: {OrderStatus.delivered, OrderStatus.finished},
              since: ('delivered_at', today),
            ),
          ]),
        );
      });

  /// The signed-in kurir's last [limit] trips.
  Future<CourierHistory> readCourierHistory({required int limit}) async {
    final view = await db.rpc('courier_history', {
      'p_limit': limit,
      'p_utc_offset': DateTime.now().timeZoneOffset.inMinutes,
    });
    return (
      earned: (view['earned'] as num).toDouble(),
      delivered: view['delivered'] as int,
      days: {
        for (final MapEntry(:key, :value) in (view['days'] as Map).entries)
          DateTime.parse(key as String): (value as num).toDouble(),
      },
      trips: [
        for (final row in view['trips'] as List)
          OrderApp.fromJson(row as Map<String, dynamic>),
      ],
    );
  }

  /// First-come claim. False if another kurir was faster.
  Future<bool> claimOrder(String id) async {
    try {
      await _step('claim_order', id);
      return true;
    } on AppException catch (e) {
      if (e.code == 'order_not_available') return false;
      rethrow;
    }
  }

  /// Tolak: it does not ring for this kurir again, but stays in the pool.
  Future<void> declineOrder(String id) => db.rpc('decline_order', {'p_id': id});

  /// Lepas: returns a `claimed` order to the pool. Not possible once `inTransit`.
  Future<void> releaseOrder(String id) => db.rpc('release_order', {'p_id': id});

  Future<OrderApp> markInTransit(String id) => _step('mark_in_transit', id);

  Future<OrderApp> markDelivered(String id) => _step('mark_delivered', id);

  // ── Admin ──────────────────────────────────────────────────────────────────

  /// The customer did not pay. Ends an order that is `inTransit` or `delivered`: the kurir gets the
  /// cut and the ongkir back, and the shop keeps its money (ADR-0014).
  Future<OrderApp> closeUnpaid(String id, String reason) =>
      _step('close_unpaid_order', id, {'p_reason': reason});

  Future<OrderApp> _step(
    String step,
    String id, [
    Map<String, dynamic> params = const {},
  ]) async {
    final row = await db.rpc(step, {'p_id': id, ...params});
    return OrderApp.fromJson(row as Map<String, dynamic>);
  }

  Future<List<OrderApp>> _orders(
    Map<String, Object?> equals, {
    DateTimeRange? createdIn,
    Set<OrderStatus> statuses = const {},
    (String column, DateTime moment)? since,
    int limit = 0,
  }) async {
    final rows = await db.select(
      'orders',
      equals: equals,
      oneOf: {
        if (statuses.isNotEmpty)
          'status': [
            for (final status in statuses)
              status == OrderStatus.inTransit
                  ? 'IN_TRANSIT'
                  : status.name.toUpperCase(),
          ],
      },
      createdIn: createdIn,
      since: since,
      limit: limit,
    );
    return rows.map(OrderApp.fromJson).toList();
  }

  // ── Cart, on the phone only ────────────────────────────────────────────────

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

  void clearLocalNote() {
    localStorageService.deleteNote();
  }

  void clearLocalProductOrders() {
    localStorageService.deleteProductOrders();
  }
}
