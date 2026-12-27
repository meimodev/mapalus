import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';

/// Whose balance: a courier, by their own id, or a shop. Someone who is both has two.
typedef BalanceOwner = ({String? driverId, String? partnerId});

typedef BalanceView = ({double amount, List<BalanceEntry> entries});

/// Courier and shop balances (ADR-0014). Orders move them inside the database; an admin records the rest.
class BalanceRepo {
  BalanceRepo(this._db);

  final SupabaseService _db;

  /// The balance and its newest lines.
  Stream<BalanceView> watch(BalanceOwner owner) {
    final where = switch (owner) {
      (driverId: final id?, partnerId: _) => ('driver_id', id),
      (driverId: _, partnerId: final id?) => ('partner_id', id),
      _ => throw ArgumentError.value(owner),
    };
    return _db.watch('balance_entries', () async {
      final (rows, all) = await (
        _db.select('balance_entries', equals: {where.$1: where.$2}, limit: 100),
        _sums(),
      ).wait;
      return (
        amount: all[where.$2] ?? 0,
        entries: rows.map(BalanceEntry.fromJson).toList(),
      );
    }, where: where);
  }

  /// Admin: every balance, by courier or shop id. Who never had a line is not in it.
  Stream<Map<String, double>> watchAll() => _db.watch('balance_entries', _sums);

  Future<Map<String, double>> _sums() async => {
    for (final row in await _db.rpc('balances') as List)
      (row['driver_id'] ?? row['partner_id']) as String: (row['amount'] as num)
          .toDouble(),
  };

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
