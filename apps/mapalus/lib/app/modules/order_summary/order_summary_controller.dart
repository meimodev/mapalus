import 'package:mapalus/app/modules/cart/cart_controller.dart';
import 'package:mapalus/app/modules/order_summary/order_summary_state.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'order_summary_controller.g.dart';

@riverpod
class OrderSummaryNotifier extends _$OrderSummaryNotifier {
  @override
  Future<OrderSummaryState> build() async {
    final appRepo = ref.read(appRepoProvider);
    final partnerRepo = ref.read(partnerRepoProvider);
    final userRepo = ref.read(userRepoProvider);

    // Products/voucher live on the cart (single source of truth); the summary
    // only needs the basket's partner to size the ongkir.
    final cart = ref.read(cartProvider);
    final partnerId = cart.productOrders.isEmpty
        ? ''
        : cart.productOrders.first.product.partnerId;

    final partner = partnerId.isEmpty
        ? null
        : await partnerRepo.getPartners(
            GetPartnerRequest(partnerId: partnerId),
          );
    final modifiers = await appRepo.getDeliveryModifiers();
    final user = await userRepo.getSignedUser();
    final deliveryTimes = await appRepo.getDeliveryTimes();

    return OrderSummaryState(
      partner: partner,
      modifiers: modifiers,
      user: user,
      deliveryTimes: deliveryTimes,
    );
  }

  void onSelectedDeliveryLocation(Location location) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(deliveryLocation: location));
    _calculateOutputs();
  }

  void onSelectedPayment(PaymentMethod value, String title) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(paymentMethod: value, paymentMethodText: title),
    );
    _calculateOutputs();
  }

  void onSelectedDeliveryTime(DeliveryTime value, String title) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(deliveryTime: value, deliveryTimeText: title),
    );
    _calculateOutputs();
  }

  /// Drop the chosen slot — used when the delivery-mode tab switches so the
  /// selection always matches the visible tab.
  void clearDeliveryTime() {
    final current = state.value;
    if (current == null || current.deliveryTime == null) return;
    state = AsyncData(
      current.copyWith(deliveryTime: null, deliveryTimeText: null),
    );
    _calculateOutputs();
  }

  void _calculateOutputs() {
    final current = state.value;
    if (current == null) return;
    final enable =
        current.deliveryLocation != null &&
        current.deliveryTime != null &&
        current.paymentMethod != null;
    state = AsyncData(current.copyWith(enableMainButton: enable));
  }
}
