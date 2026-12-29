import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'balance_controller.g.dart';

// The live stream retries by itself.
Duration? _noRetry(int retryCount, Object error) => null;

/// The balance of the service in use: one account that is both shop and kurir has two (ADR-0014).
@Riverpod(retry: _noRetry)
Stream<({double amount, ListPage<BalanceEntry> entries})> myBalance(Ref ref) {
  final window = ref.watch(listWindowProvider(balanceList));
  final (id, partnerId) = ref.watch(
    currentUserProvider.select((user) => (user?.id, user?.partnerId)),
  );
  final kurir = ref.watch(partnerModeProvider) == PartnerMode.kurir;
  if ((kurir ? id : partnerId) == null) {
    return Stream.value((amount: 0, entries: pageOf(const [], window)));
  }
  return ref
      .watch(balanceRepoProvider)
      .watch(
        kurir
            ? (driverId: id, partnerId: null)
            : (driverId: null, partnerId: partnerId),
        limit: window.rows + 1,
      )
      .map((v) => (amount: v.amount, entries: pageOf(v.entries, window)));
}

const balanceList = 'balance';

@riverpod
Future<BalanceSettings> balanceSettings(Ref ref) =>
    ref.watch(appRepoProvider).getBalanceSettings();

/// Whether there is a balance to show: not before Mapalus uses balances.
@riverpod
bool balanceInUse(Ref ref) {
  final active = ref.watch(balanceSettingsProvider).value?.active ?? false;
  final balance = ref.watch(myBalanceProvider).value;
  return balance != null && (active || balance.entries.rows.isNotEmpty);
}
