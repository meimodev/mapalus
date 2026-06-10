import 'dart:async';

import 'package:mapalus/app/modules/order_detail/order_detail_state.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

part 'order_detail_controller.g.dart';

@riverpod
class OrderDetailNotifier extends _$OrderDetailNotifier {
  StreamSubscription<OrderApp>? _orderStream;

  @override
  Future<OrderDetailState> build(OrderApp order) async {
    ref.onDispose(() {
      _orderStream?.cancel();
    });

    listenToOrderDetail(order.id);

    return OrderDetailState(order: order);
  }

  void listenToOrderDetail(String orderId) {
    final orderRepo = ref.read(orderRepoProvider);
    _orderStream = orderRepo.readOrderDetailStream(orderId).listen((event) {
      final current = state.value;
      if (current != null) {
        state = AsyncData(current.copyWith(order: event, loading: false));
      }
    });
  }

  void onPressedViewMaps(OrderApp order) {
    final latitude = order.delivery!.destination.latitude;
    final longitude = order.delivery!.destination.longitude;
    final url =
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude';
    // ignore: deprecated_member_use
    launch(url);
  }

  /// Submits the consumer's rating. This is the live delivered→finished
  /// transition (ADR-0005): the Penilaian *is* the confirm-receipt, so this
  /// writes `status: finished`, `finishedAt`, and `rating` together.
  Future<void> onRateOrder(
    OrderApp order, {
    required double merchantRate,
    double driverRate = 0,
    List<String> tags = const [],
    String message = '',
  }) async {
    final orderRepo = ref.read(orderRepoProvider);
    final current = state.value;
    if (current == null) return;

    state = AsyncData(current.copyWith(loading: true));
    const uuid = Uuid();
    final now = DateTime.now();
    final rating = Rating(
      id: uuid.v4(),
      orderId: order.id,
      userId: order.orderBy.documentId,
      partnerId: order.partnerId,
      createdAt: now,
      rate: merchantRate,
      driverRate: driverRate,
      driverId: order.driverId,
      tags: tags,
      message: message,
    );

    await orderRepo.updateOrder(
      UpdateOrderRequest(
        orderApp: order.copyWith(
          rating: rating,
          status: OrderStatus.finished,
          finishedAt: order.finishedAt ?? now,
          lastUpdate: now,
        ),
      ),
    );
    state = AsyncData(current.copyWith(loading: false));
  }

  void onPressedSeeTransferStatus(OrderApp order) {
    final adminPhone = AppRepo.adminPhone.phoneCleanUseCountryCode;
    final message =
        '*VERIFY TRANSFER*\n'
        '${order.id}\n\n'
        '${order.orderBy.name} - ${order.orderBy.phone.phoneCleanUseZero}\n'
        '${order.payment.amount.formatNumberToCurrency()}\n\n'
        '_${DateTime.now().EEEEddMMMyyyy} ${DateTime.now().HHmm}_\n';
    final waUri = Uri.parse('whatsapp://send?phone=$adminPhone&text=$message');
    launchUrl(waUri);
  }
}
