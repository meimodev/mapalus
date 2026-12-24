import 'package:mapalus_flutter_commons/models/delivery_modifiers.dart';
import 'package:mapalus_flutter_commons/models/voucher.dart';

/// Order prices in whole rupiah. `place_order` recalculates them in SQL and refuses the order if the
/// totals differ, so every amount is rounded here exactly as it is there. Shared cases:
/// supabase/tests/pricing_cases.json.
double lineTotal(double quantity, double price) =>
    (quantity * price).roundToDouble();

extension XDeliveryModifiersPricing on DeliveryModifiers {
  /// Ongkir after the slot discount (a fraction). An empty basket costs nothing.
  double chargedFee({
    required double distanceKm,
    required double weightGram,
    double slotDiscount = 0,
  }) {
    if (weightGram == 0) return 0;
    final fee = feeFor(distanceKm: distanceKm, weightGram: weightGram);
    return (fee - fee * (slotDiscount < 0 ? 0 : slotDiscount)).roundToDouble();
  }
}

extension XVoucherPricing on Voucher {
  /// Rupiah taken off [subtotal]: nothing below the minimum order, and never more than the cap.
  double discountOn(double subtotal) {
    if (subtotal < minimumOrder) return 0;
    final off = (subtotal * discount).roundToDouble();
    return maximumDiscount > 0 && off > maximumDiscount ? maximumDiscount : off;
  }
}
