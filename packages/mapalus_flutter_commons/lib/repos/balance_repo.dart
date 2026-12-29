import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';

/// Whose balance: a courier, by their own id, or a shop. Someone who is both has two.
typedef BalanceOwner = ({String? driverId, String? partnerId});

/// A courier or shop with their balance, 0 if they never had a line.
typedef BalanceAccount = ({
  BalanceOwner owner,
  String name,
  String phone,
  double amount,
});

typedef BalanceView = ({double amount, List<BalanceEntry> entries});

/// Courier and shop balances (ADR-0014). Orders move them inside the database; an admin records the rest.
class BalanceRepo {
  BalanceRepo(this._db);

  final SupabaseService _db;

  /// The balance and its newest [limit] lines.
  Stream<BalanceView> watch(BalanceOwner owner, {int limit = 100}) {
    final where = switch (owner) {
      (driverId: final id?, partnerId: _) => ('driver_id', id),
      (driverId: _, partnerId: final id?) => ('partner_id', id),
      _ => throw ArgumentError.value(owner),
    };
    return _db.watch('balance_entries', () async {
      final own = {where.$1: where.$2};
      final (rows, sums) = await (
        _db.select('balance_entries', equals: own, limit: limit),
        _db.rpc('balances', const {}, own),
      ).wait;
      final sum = (sums as List).firstOrNull?['amount'] as num?;
      return (
        amount: sum?.toDouble() ?? 0,
        entries: rows.map(BalanceEntry.fromJson).toList(),
      );
    }, where: where);
  }

  /// Admin: the first [limit] shops or couriers, the highest balance first, and what everyone is owed
  /// together.
  // ponytail: refetches when money moves, not when someone is renamed or joins; open the page again for that.
  Stream<({double owed, List<BalanceAccount> accounts})> watchAccounts({
    required bool shops,
    String search = '',
    required int limit,
  }) => _db.watch('balance_entries', () async {
    final view = await _db.rpc('balance_accounts', {
      'p_shops': shops,
      'p_search': search,
      'p_limit': limit,
    });
    return (
      owed: (view['owed'] as num).toDouble(),
      accounts: [
        for (final row in view['accounts'] as List)
          (
            owner: (
              driverId: row['driver_id'] as String?,
              partnerId: row['partner_id'] as String?,
            ),
            name: row['name'] as String,
            phone: row['phone'] as String,
            amount: (row['amount'] as num).toDouble(),
          ),
      ],
    );
  });

  /// Admin. A payout is a positive [amount]. Send the same [id] again after a lost answer: it is
  /// recorded once.
  Future<BalanceEntry> record(
    String id, {
    required BalanceOwner owner,
    required BalanceKind kind,
    required double amount,
    String reference = '',
    String note = '',
  }) async {
    final row = await _db.rpc('record_balance', {
      'p_id': id,
      'p_kind': switch (kind) {
        BalanceKind.topUp => 'TOP_UP',
        BalanceKind.payout => 'PAYOUT',
        BalanceKind.correction => 'CORRECTION',
        _ => throw ArgumentError.value(kind),
      },
      'p_amount': amount,
      'p_driver_id': owner.driverId,
      'p_partner_id': owner.partnerId,
      'p_reference': reference,
      'p_note': note,
    });
    return BalanceEntry.fromJson(row as Map<String, dynamic>);
  }
}
