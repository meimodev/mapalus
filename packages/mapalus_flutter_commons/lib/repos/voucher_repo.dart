import 'package:mapalus_flutter_commons/models/models.dart';

/// Resolves a typed voucher **code** into a [Voucher] carrying a discount
/// *fraction* of the product subtotal.
///
/// Firestore-backed redemption is future scope (see CONTEXT.md "Voucher"). For
/// now this is a stub over a small table of demo codes — an unknown code
/// resolves to `null` (an error to the caller), never a silent discount.
class VoucherRepo {
  const VoucherRepo();

  // TODO(voucher): replace with a Firestore lookup of `vouchers/{code}`.
  static const _demo = <String, double>{
    'HEMAT10': 0.10,
    'HEMAT20': 0.20,
    'ONGKIR5': 0.05,
  };

  /// Returns the resolved [Voucher], or `null` if [code] is unknown/inactive.
  Future<Voucher?> redeem(String code) async {
    final normalized = code.trim().toUpperCase();
    final fraction = _demo[normalized];
    if (fraction == null) return null;
    return Voucher(id: normalized, code: normalized, discount: fraction);
  }
}
