import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Resolves a typed voucher **code** into a [Voucher] carrying a discount
/// *fraction* of the product subtotal, and lists a user's saved vouchers.
///
/// Voucher *issuance* is future scope (see CONTEXT.md "Voucher"); [redeem] is a
/// stub over a small table of demo codes — an unknown code resolves to `null`
/// (an error to the caller), never a silent discount.
class VoucherRepo {
  final FirestoreService _fireStore;

  const VoucherRepo({required FirestoreService fireStore})
    : _fireStore = fireStore;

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

  /// A user's saved vouchers (`users/{userId}/vouchers`). Empty in prod until
  /// issuance ships.
  Future<List<Voucher>> listForUser(String userId) async {
    final res = await _fireStore.getUserVouchers(userId);
    return res.map(Voucher.fromJson).toList();
  }
}
