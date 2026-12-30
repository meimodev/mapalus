import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'balance_controller.g.dart';

// The live stream retries by itself.
Duration? _noRetry(int retryCount, Object error) => null;

/// Whose balance the service in use has: one account that is both shop and kurir has two (ADR-0014).
@riverpod
BalanceOwner? balanceOwner(Ref ref) {
  final (id, partnerId) = ref.watch(
    currentUserProvider.select((user) => (user?.id, user?.partnerId)),
  );
  final kurir = ref.watch(partnerModeProvider) == PartnerMode.kurir;
  if ((kurir ? id : partnerId) == null) return null;
  return kurir
      ? (driverId: id, partnerId: null)
      : (driverId: null, partnerId: partnerId);
}

/// The balance of the service in use.
@Riverpod(retry: _noRetry)
Stream<({double amount, ListPage<BalanceEntry> entries})> myBalance(Ref ref) {
  final window = ref.watch(listWindowProvider(balanceList));
  final owner = ref.watch(balanceOwnerProvider);
  if (owner == null) {
    return Stream.value((amount: 0, entries: pageOf(const [], window)));
  }
  return ref
      .watch(balanceRepoProvider)
      .watch(owner, limit: window.rows + 1)
      .map((v) => (amount: v.amount, entries: pageOf(v.entries, window)));
}

const balanceList = 'balance';

@riverpod
Future<BalanceSettings> balanceSettings(Ref ref) =>
    ref.watch(appRepoProvider).getBalanceSettings();

/// Whether there is a balance to show: not before Mapalus uses balances. A courier fills theirs before that, as soon
/// as there is an account to transfer to.
@riverpod
bool balanceInUse(Ref ref) {
  final settings = ref.watch(balanceSettingsProvider).value;
  final kurir = ref.watch(balanceOwnerProvider)?.driverId != null;
  final balance = ref.watch(myBalanceProvider).value;
  return balance != null &&
      ((settings?.active ?? false) ||
          (kurir && (settings?.canTopUp ?? false)) ||
          balance.entries.rows.isNotEmpty);
}

/// The withdrawals of the service in use, newest first (ADR-0019).
// ponytail: a history line older than the newest 100 does not say how its withdrawal ended.
@Riverpod(retry: _noRetry)
Stream<List<Withdrawal>> myWithdrawals(Ref ref) {
  final owner = ref.watch(balanceOwnerProvider);
  if (owner == null) return Stream.value(const []);
  return ref
      .watch(balanceRepoProvider)
      .watchWithdrawals(owner: owner, limit: 100);
}

/// The one that waits for an admin, or else the last one while they have not read how it ended.
@riverpod
Withdrawal? currentWithdrawal(Ref ref) {
  final last = ref.watch(myWithdrawalsProvider).value?.firstOrNull;
  return last == null || last.seen ? null : last;
}

/// The newest top-up of the service in use (ADR-0020).
@Riverpod(retry: _noRetry)
Stream<TopUp?> latestTopUp(Ref ref) {
  final owner = ref.watch(balanceOwnerProvider);
  if (owner == null) return Stream.value(null);
  return ref
      .watch(balanceRepoProvider)
      .watchTopUps(owner: owner, limit: 1)
      .map((topUps) => topUps.firstOrNull);
}

/// The one that waits for an admin, or else the last one while they have not read how it ended.
@riverpod
TopUp? currentTopUp(Ref ref) {
  final last = ref.watch(latestTopUpProvider).value;
  return last == null || last.seen ? null : last;
}
