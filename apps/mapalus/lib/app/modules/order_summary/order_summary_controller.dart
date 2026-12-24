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

    // Products/voucher live on the cart (single source of truth); the summary
    // only needs the basket's partner to size the ongkir.
    final cart = ref.read(cartProvider);
    final partnerId = cart.productOrders.isEmpty
        ? ''
        : cart.productOrders.first.product.partnerId;

    final partner = partnerId.isEmpty
        ? null
        : await partnerRepo.fetchPartner(partnerId);
    final modifiers = await appRepo.getDeliveryModifiers();
    final deliveryTimes = await appRepo.getDeliveryTimes();

    return OrderSummaryState(
      partner: partner,
      modifiers: modifiers,
      deliveryTimes: deliveryTimes,
      deliveryTime: _nowSlot(deliveryTimes),
      // The only one offered, whatever the account saved as preferred before.
      paymentMethod: PaymentMethod.cash,
    );
  }

  void onSelectedDeliveryLocation(Location location) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(deliveryLocation: location));
    _calculateOutputs();
  }

  /// Helps the courier find the door: a landmark or house number, for this order only.
  void onChangedLandmark(String text) {
    final current = state.value;
    final location = current?.deliveryLocation;
    if (current == null || location == null) return;
    state = AsyncData(
      current.copyWith(
        deliveryLocation: location.copyWith(detail: text.trim()),
      ),
    );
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

  /// Keeps the selection matching the visible tab: "Antar sekarang" has only
  /// one slot, so it is chosen at once; a scheduled one is the customer's pick.
  void onDeliveryTab({required bool now}) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        deliveryTime: now ? _nowSlot(current.deliveryTimes) : null,
        deliveryTimeText: null,
      ),
    );
    _calculateOutputs();
  }

  /// Null while it is closed.
  DeliveryTime? _nowSlot(List<DeliveryTime> times) =>
      times.where((t) => t.isNow && t.available).firstOrNull;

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
