import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ordering_controller.g.dart';

@riverpod
class OrderingNotifier extends _$OrderingNotifier {
  @override
  void build() {}

  /// Sends [order] and clears the basket. The database tells the merchant.
  Future<OrderApp> placeOrder(OrderApp order) async {
    final orderRepo = ref.read(orderRepoProvider);
    final created = await orderRepo.createOrder(PostOrderRequest(order: order));
    orderRepo.clearLocalProductOrders();
    orderRepo.clearLocalNote();
    return created;
  }
}
