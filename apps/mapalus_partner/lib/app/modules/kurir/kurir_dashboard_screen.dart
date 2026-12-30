import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/modules/kurir/tabs/history_tab.dart';
import 'package:mapalus_partner/app/modules/kurir/tabs/home_tab.dart';
import 'package:mapalus_partner/app/modules/kurir/tabs/queue_tab.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// Kurir (delivery driver) home. Distinct from the intercity
/// `DriverDashboardScreen`. The tabs are for an approved Driver; otherwise it
/// shows the verification state. See CONTEXT.md "Pengantaran lewat kurir".
class KurirDashboardScreen extends ConsumerWidget {
  const KurirDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final driverAsync = ref.watch(currentDriverProvider);
    final driver = driverAsync.value; // what we have, while it retries
    if (driver != null && driver.status.canClaim) return _KurirTabs(driver);

    return ScreenWrapper(
      padding: EdgeInsets.symmetric(horizontal: BaseSize.w20),
      // The gear shows in every state — loading, error, not registered, waiting — or a kurir is
      // stranded with no way back to the mode-gate. Approved, it is on [HomeTab].
      // CONTEXT.md "Ganti layanan (mode escape)".
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h16,
          const Align(
            alignment: Alignment.centerRight,
            child: SettingsGearButton(),
          ),
          Expanded(
            child: driverAsync.when(
              skipError: true,
              loading: () => const Center(child: MLoading()),
              error: (e, _) => Center(
                child: MEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Gagal memuat',
                  subtitle: AppException.messageOf(e),
                ),
              ),
              data: (driver) => driver == null
                  ? _NotRegistered(
                      onRegister: () => context.pushNamed('kurir-onboarding'),
                    )
                  : _AwaitingVerification(driver: driver),
            ),
          ),
        ],
      ),
    );
  }
}

class _KurirTabs extends ConsumerStatefulWidget {
  const _KurirTabs(this.driver);
  final Driver driver;

  @override
  ConsumerState<_KurirTabs> createState() => _KurirTabsState();
}

class _KurirTabsState extends ConsumerState<_KurirTabs> {
  void _open(int tab) => ref.read(kurirTabProvider.notifier).open(tab);

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(kurirTabProvider);
    final pool = ref.watch(kurirPoolProvider).value ?? const [];
    final waiting = pool.where((order) => !order.isOnDemand).length;
    final hasBalance = ref.watch(balanceInUseProvider);
    void openBalance() => hasBalance ? _open(3) : context.pushNamed('balance');
    final tabs = [
      (
        label: 'Dashboard',
        icon: Icons.dashboard_rounded,
        count: 0,
        body: HomeTab(
          driver: widget.driver,
          onOpenQueue: () => _open(1),
          onTopUp: openBalance,
        ),
      ),
      (
        label: 'Antrean',
        icon: Icons.move_to_inbox_rounded,
        count: waiting,
        body: QueueTab(onClaimed: () => _open(0), onTopUp: openBalance),
      ),
      (
        label: 'Riwayat',
        icon: Icons.history_rounded,
        count: 0,
        // Only while it is open: every change to an order would load it again.
        body: tab == 2 ? const HistoryTab() : const SizedBox.shrink(),
      ),
      // Last, so the others keep their place when it comes or goes.
      if (hasBalance)
        (
          label: 'Saldo',
          icon: Icons.account_balance_wallet_rounded,
          count: 0,
          body: const BalanceScreen(asTab: true),
        ),
    ];
    final selected = tab < tabs.length ? tab : 0;

    return Scaffold(
      backgroundColor: context.colors.canvas,
      body: IndexedStack(
        index: selected,
        children: [for (final tab in tabs) tab.body],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.surface,
          border: Border(top: BorderSide(color: context.colors.border)),
        ),
        // Every label shows: on the road there is no time to guess an icon.
        child: NavigationBar(
          selectedIndex: selected,
          onDestinationSelected: _open,
          destinations: [
            for (final tab in tabs)
              NavigationDestination(
                icon: Badge.count(
                  count: tab.count,
                  isLabelVisible: tab.count > 0,
                  child: Icon(tab.icon),
                ),
                label: tab.label,
              ),
          ],
        ),
      ),
    );
  }
}

class _NotRegistered extends StatelessWidget {
  const _NotRegistered({required this.onRegister});
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: MEmptyState(
        icon: Icons.local_shipping_outlined,
        title: 'Daftar sebagai kurir',
        subtitle:
            'Kamu belum terdaftar sebagai kurir. Daftar dulu untuk mulai '
            'mengambil pesanan.',
        actionLabel: 'Daftar kurir',
        onAction: onRegister,
      ),
    );
  }
}

class _AwaitingVerification extends StatelessWidget {
  const _AwaitingVerification({required this.driver});
  final Driver driver;

  @override
  Widget build(BuildContext context) {
    if (driver.status == DriverStatus.suspended) {
      return const Center(
        child: SingleChildScrollView(
          child: Column(
            children: [
              MEmptyState(
                icon: Icons.block_rounded,
                title: 'Akun kurir ditangguhkan',
                subtitle:
                    'Hubungi admin Mapalus untuk mengaktifkannya kembali.',
                actionLabel: 'Hubungi admin',
                onAction: contactAdmin,
              ),
              // Their money is still theirs to withdraw.
              TopUpNotice(),
              WithdrawalNotice(),
              BalanceCard(),
            ],
          ),
        ),
      );
    }
    return const Center(
      child: MEmptyState(
        icon: Icons.hourglass_top_rounded,
        title: 'Menunggu verifikasi',
        subtitle:
            'Akun kurir kamu sedang ditinjau admin. Kamu bisa mengambil '
            'pesanan setelah disetujui.',
      ),
    );
  }
}
