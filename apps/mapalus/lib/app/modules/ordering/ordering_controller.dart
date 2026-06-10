import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ordering_controller.g.dart';

@riverpod
class OrderingNotifier extends _$OrderingNotifier {
  @override
  void build() {}

  /// Persists [order], notifies the partner of a new order, and clears the
  /// local cart. Returns the created order (with its server-assigned id).
  Future<OrderApp> placeOrder(OrderApp order) async {
    final orderRepo = ref.read(orderRepoProvider);
    final appRepo = ref.read(appRepoProvider);
    final partnerRepo = ref.read(partnerRepoProvider);

    final createdOrder = await orderRepo.createOrder(
      PostOrderRequest(order: order),
    );

    final partner = await partnerRepo.getPartners(
      GetPartnerRequest(partnerId: order.partnerId),
    );

    if (partner != null) {
      await appRepo.sendNotification(
        PostNotificationRequest(
          title: 'PESANAN BARU',
          body:
              'Rp. ${order.payment.amount.formatNumberToCurrency()} - '
              '${order.products.length} Produk - '
              'Antar ${order.delivery!.deliveryTimeShort}',
          destination: partner.fcmToken,
          data: {'order_id': createdOrder.id, 'type': 'new_order'},
        ),
      );
    }

    orderRepo.clearLocalProductOrders();
    orderRepo.clearLocalNote();

    return createdOrder;
  }
}
