import 'dart:io';
import 'dart:typed_data';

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
  BalanceRepo(this._db, this._storage);

  final SupabaseService _db;
  final OnlineStorageService _storage;

  /// The balance and its newest [limit] lines.
  Stream<BalanceView> watch(BalanceOwner owner, {int limit = 100}) {
    final where = _of(owner);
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

  static (String, String) _of(BalanceOwner owner) => switch (owner) {
    (driverId: final id?, partnerId: _) => ('driver_id', id),
    (driverId: _, partnerId: final id?) => ('partner_id', id),
    _ => throw ArgumentError.value(owner),
  };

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

  // ── Withdrawals (ADR-0019) ─────────────────────────────────────────────────

  /// Newest first; those of one [owner], or for an admin of everyone. No [limit] gives all of them.
  Stream<List<Withdrawal>> watchWithdrawals({
    BalanceOwner? owner,
    List<WithdrawalStatus> statuses = WithdrawalStatus.values,
    int limit = 0,
  }) {
    final where = owner == null ? null : _of(owner);
    return _db.watch('withdrawals', () async {
      final rows = await _db.select(
        'withdrawals',
        equals: {?where?.$1: ?where?.$2},
        oneOf: {
          'status': [for (final status in statuses) status.name.toUpperCase()],
        },
        limit: limit,
      );
      return rows.map(Withdrawal.fromJson).toList();
    }, where: where);
  }

  /// Asks for [amount] of the courier's own balance, or of their shop's with [partnerId]. It leaves the balance
  /// at once, and comes back when an admin rejects it. Send the same [id] again after a lost answer: it is asked once.
  Future<void> requestWithdrawal(
    String id, {
    required double amount,
    required String bank,
    required String accountNumber,
    required String accountOwner,
    String? partnerId,
  }) => _db.rpc('request_withdrawal', {
    'p_id': id,
    'p_amount': amount,
    'p_bank': bank,
    'p_account_number': accountNumber,
    'p_account_owner': accountOwner,
    'p_partner_id': ?partnerId,
  });

  /// Whoever asked has read how it ended.
  Future<void> markWithdrawalSeen(String id) =>
      _db.update('withdrawals', id, {'seen': true});

  /// Admin, before the transfer: agrees to it.
  Future<void> approveWithdrawal(String id) =>
      _db.rpc('approve_withdrawal', {'p_id': id});

  /// Admin: the money is transferred. Tells whoever asked.
  Future<void> completeWithdrawal(String id, {required String reference}) =>
      _db.rpc('complete_withdrawal', {'p_id': id, 'p_reference': reference});

  /// Admin: gives the money back to the balance, and tells whoever asked why.
  Future<void> rejectWithdrawal(String id, {required String reason}) =>
      _db.rpc('reject_withdrawal', {'p_id': id, 'p_reason': reason});

  // ── Top-ups (ADR-0020) ─────────────────────────────────────────────────────

  static const _proofBucket = 'transfer-proofs';
  static String _proofPath(BalanceOwner owner) => '${_of(owner).$2}/proof.jpg';
  static BalanceOwner _ownerOf(TopUp topUp) =>
      (driverId: topUp.driverId, partnerId: topUp.partnerId);

  /// Leaves no bank details behind once an admin decided or the account is deleted.
  static Future<void> removeProof(
    OnlineStorageService storage,
    BalanceOwner owner,
  ) => storage.remove(_proofBucket, [_proofPath(owner)]);

  /// Newest first; those of one [owner], or for an admin of everyone. No [limit] gives all of them.
  Stream<List<TopUp>> watchTopUps({
    BalanceOwner? owner,
    List<TopUpStatus> statuses = TopUpStatus.values,
    int limit = 0,
  }) {
    final where = owner == null ? null : _of(owner);
    return _db.watch('top_ups', () async {
      final rows = await _db.select(
        'top_ups',
        equals: {?where?.$1: ?where?.$2},
        oneOf: {
          'status': [for (final status in statuses) status.name.toUpperCase()],
        },
        limit: limit,
      );
      return rows.map(TopUp.fromJson).toList();
    }, where: where);
  }

  /// The [owner] has transferred [amount], and [proof] shows it. Send the same [id] again after a lost answer: it is
  /// asked once.
  Future<void> requestTopUp(
    String id, {
    required BalanceOwner owner,
    required double amount,
    required File proof,
  }) async {
    // The proof cannot be sent again once the request is there.
    if (await _db.selectById('top_ups', id) != null) return;
    await _storage.uploadPrivate(proof, _proofBucket, _proofPath(owner));
    await _db.rpc('request_top_up', {
      'p_id': id,
      'p_amount': amount,
      'p_partner_id': ?owner.partnerId,
    });
  }

  /// Whoever asked has read how it ended.
  Future<void> markTopUpSeen(String id) =>
      _db.update('top_ups', id, {'seen': true});

  /// Admin: the photo with a request that waits. Null if there is none.
  Future<Uint8List?> topUpProof(BalanceOwner owner) =>
      _storage.download(_proofBucket, _proofPath(owner));

  /// Admin: the money is on the bank account. Adds it to the balance, and tells whoever asked.
  Future<void> confirmTopUp(TopUp topUp, {required String reference}) async {
    await _db.rpc('confirm_top_up', {
      'p_id': topUp.id,
      'p_reference': reference,
    });
    // Last, so that a refused reference does not cost the admin the proof.
    await removeProof(_storage, _ownerOf(topUp));
  }

  /// Admin: adds nothing, and tells whoever asked why.
  Future<void> rejectTopUp(TopUp topUp, {required String reason}) async {
    await _db.rpc('reject_top_up', {'p_id': topUp.id, 'p_reason': reason});
    await removeProof(_storage, _ownerOf(topUp));
  }
}
