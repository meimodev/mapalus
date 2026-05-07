import 'package:mapalus/app/modules/ordering/ordering_state.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ordering_controller.g.dart';

@riverpod
class OrderingNotifier extends _$OrderingNotifier {
  @override
  Future<OrderingState> build(OrderApp order) async {
    final orderRepo = ref.read(orderRepoProvider);
    final appRepo = ref.read(appRepoProvider);
    final partnerRepo = ref.read(partnerRepoProvider);

    await orderRepo.createOrder(PostOrderRequest(order: order));

    final partner = await partnerRepo.getPartners(
      GetPartnerRequest(partnerId: order.partnerId),
    );

    await appRepo.sendNotification(
      PostNotificationRequest(
        title: 'PESANAN BARU',
        body:
            'Rp. ${order.payment.amount.formatNumberToCurrency()} - '
            '${order.products.length} Produk - '
            'Antar ${order.delivery!.selectedTime.name.translate}',
        destination: partner!.fcmToken,
      ),
    );

    orderRepo.clearLocalProductOrders();
    orderRepo.clearLocalNote();

    return OrderingState(order: order, isLoading: false);
  }
}
