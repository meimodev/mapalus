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
    final orderRepo = ref.read(orderRepoProvider);
    final appRepo = ref.read(appRepoProvider);
    final partnerRepo = ref.read(partnerRepoProvider);
    final userRepo = ref.read(userRepoProvider);

    final products = await orderRepo.readLocalProductOrders();
    final partner = await partnerRepo.getPartners(
      GetPartnerRequest(
        partnerId: products.first.product.partnerId,
      ),
    );
    final modifiers = await appRepo.getDeliveryModifiers();
    final user = await userRepo.getSignedUser();
    final deliveryTimes = await appRepo.getDeliveryTimes();

    return OrderSummaryState(
      products: products,
      partner: partner,
      modifiers: modifiers,
      user: user,
      deliveryTimes: deliveryTimes,
    );
  }

  void onSelectedDeliveryLocation(Location location) {
    final current = state.value;
    if (current == null) return;
    final updated = current.copyWith(deliveryLocation: location);
    state = AsyncData(_recomputeDeliveryFee(updated));
    _calculateOutputs();
  }

  void onSelectedVoucher(Voucher value) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(voucher: value));
    _calculateOutputs();
  }

  void onSelectedPayment(PaymentMethod value, String title) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(
      paymentMethod: value,
      paymentMethodText: title,
    ));
    _calculateOutputs();
  }

  void onSelectedDeliveryTime(DeliveryTime value, String title) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(
      deliveryTime: value,
      deliveryTimeText: title,
    ));
    _calculateOutputs();
  }

  OrderSummaryState _recomputeDeliveryFee(OrderSummaryState s) {
    if (s.deliveryLocation == null || s.modifiers == null || s.productWeight == 0) {
      return s.copyWith(deliveryFee: 0, distance: 0);
    }
    final distance = s.computeDistance();
    final fee = ref.read(orderRepoProvider).calculateDeliveryFee(
      distance,
      s.modifiers!,
      s.productWeight,
    );
    return s.copyWith(distance: distance, deliveryFee: fee);
  }

  void _calculateOutputs() {
    final current = state.value;
    if (current == null) return;
    final enable = current.deliveryLocation != null &&
        current.deliveryTime != null &&
        current.paymentMethod != null;
    state = AsyncData(current.copyWith(enableMainButton: enable));
  }

  Future<void> onPressedMakeOrder() async {
    final current = state.value;
    if (current == null) return;
    final updated = current.copyWith(selectionLoading: true);
    state = AsyncData(updated);

    state = AsyncData(updated.copyWith(selectionLoading: false));
  }
}
