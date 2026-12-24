import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

/// Resolves a typed voucher **code** into a [Voucher] carrying a discount
/// *fraction* of the product subtotal (see CONTEXT.md "Voucher").
class VoucherRepo {
  const VoucherRepo(this._db);

  final SupabaseService _db;

  /// Returns the resolved [Voucher], or `null` if [code] is unknown, expired or switched off.
  /// Throws `voucher_used` if this customer already used it.
  Future<Voucher?> redeem(String code) async {
    try {
      final row = await _db.rpc('redeem_voucher', {'p_code': code});
      return Voucher.fromJson(row as Map<String, dynamic>);
    } on AppException catch (e) {
      if (e.code == 'voucher_invalid') return null;
      rethrow;
    }
  }

  /// A user's saved vouchers. Always empty until voucher issuance exists.
  Future<List<Voucher>> listForUser(String userId) async => const [];
}
