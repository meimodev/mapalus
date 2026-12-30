import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:uuid/uuid.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';
import '../../shared/list_window.dart';

/// Saldo — what Mapalus holds for couriers and shops (ADR-0014). Orders move balances by themselves;
/// an admin records what went through the bank, and corrections.
///
/// By tab: 0 = Kurir, 1 = Toko.
final _accountsProvider = StreamProvider.autoDispose
    .family<({double owed, ListPage<BalanceAccount> page}), int>((ref, tab) {
      final window = ref.watch(listWindowProvider(_listOf(tab)));
      return ref
          .watch(balanceRepoProvider)
          .watchAccounts(
            shops: tab == 1,
            search: window.search,
            limit: window.rows + 1,
          )
          .map((v) => (owed: v.owed, page: pageOf(v.accounts, window)));
    });

String _listOf(int tab) => 'balances-$tab';

final ownerBalanceProvider = StreamProvider.autoDispose
    .family<BalanceView, BalanceOwner>(
      (ref, owner) => ref.watch(balanceRepoProvider).watch(owner),
    );

/// A shop is paid out from here; less rolls over to the next Monday.
const _minimumPayout = 50000;

class BalancesScreen extends ConsumerStatefulWidget {
  const BalancesScreen({super.key});

  @override
  ConsumerState<BalancesScreen> createState() => _BalancesScreenState();
}

class _BalancesScreenState extends ConsumerState<BalancesScreen> {
  // 0 = Kurir, 1 = Toko, 2 = Pengaturan
  int _tab = 0;
  BalanceAccount? _selected;

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (_tab == 2) {
      body = const _Settings();
    } else {
      final accountsAsync = ref.watch(_accountsProvider(_tab));
      body = accountsAsync.when(
        // Keep what we have while it retries, searches or loads more.
        skipError: true,
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AdminEmptyState(
          icon: Icons.error_outline,
          title: 'Gagal memuat saldo',
          subtitle: AppException.messageOf(e),
        ),
        data: (view) => _accounts(
          view.owed,
          view.page,
          loadingMore: accountsAsync.isLoading,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(AdminSpace.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminSegmented(
            selected: _tab,
            onChanged: (i) => setState(() {
              _tab = i;
              _selected = null;
            }),
            segments: const [
              AdminSegment('Kurir'),
              AdminSegment('Toko'),
              AdminSegment('Pengaturan'),
            ],
          ),
          const SizedBox(height: AdminSpace.x5),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _accounts(
    double owed,
    ListPage<BalanceAccount> page, {
    required bool loadingMore,
  }) {
    // Never picked for the admin: the list reorders as money moves, so that would switch accounts.
    final selected = _selected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Milik kurir dan toko: ${owed.formatBalance()}. Rekening harus berisi '
          'sedikitnya sebanyak ini.',
          style: context.adminText.body,
        ),
        const SizedBox(height: AdminSpace.x4),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 360,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AdminSearchField(
                      key: ValueKey(_tab), // each tab has its own search
                      hint: _tab == 0
                          ? 'Cari nama, telepon, atau ID'
                          : 'Cari nama atau telepon',
                      onChanged: ref
                          .read(listWindowProvider(_listOf(_tab)).notifier)
                          .search,
                    ),
                    const SizedBox(height: AdminSpace.x3),
                    Expanded(
                      child: page.rows.isEmpty
                          ? AdminEmptyState(
                              icon: Icons.account_balance_wallet_outlined,
                              title: _tab == 0
                                  ? 'Tidak ada kurir'
                                  : 'Tidak ada toko',
                            )
                          : Align(
                              alignment: Alignment.topCenter,
                              child: _AccountList(
                                accounts: page.rows,
                                selected: selected?.owner,
                                onSelect: (a) => setState(() => _selected = a),
                                footer: page.more
                                    ? LoadMoreButton(
                                        _listOf(_tab),
                                        loading: loadingMore,
                                      )
                                    : null,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AdminSpace.x5),
              Expanded(
                child: selected == null
                    ? AdminEmptyState(
                        icon: Icons.account_balance_wallet_outlined,
                        title: _tab == 0 ? 'Pilih kurir' : 'Pilih toko',
                      )
                    : _AccountDetail(account: selected),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AccountList extends StatelessWidget {
  const _AccountList({
    required this.accounts,
    required this.selected,
    required this.onSelect,
    this.footer,
  });

  final List<BalanceAccount> accounts;
  final Widget? footer;
  final BalanceOwner? selected;
  final ValueChanged<BalanceAccount> onSelect;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(AdminSpace.x2),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: accounts.length + (footer == null ? 0 : 1),
        itemBuilder: (_, i) {
          if (i == accounts.length) return footer;
          final a = accounts[i];
          return Material(
            color: a.owner == selected
                ? context.colors.brandTile
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AdminRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(AdminRadius.md),
              onTap: () => onSelect(a),
              child: Padding(
                padding: const EdgeInsets.all(AdminSpace.x3),
                child: OnBrandTile(
                  active: a.owner == selected,
                  builder: (context) => Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.name, style: context.adminText.bodyStrong),
                            if (a.phone.isNotEmpty) // two can share a name
                              Text(a.phone, style: context.adminText.small),
                            if (a.owner.driverId case final id?)
                              Text('ID $id', style: context.adminText.small),
                            if (a.owner.partnerId != null &&
                                a.amount >= _minimumPayout)
                              Text(
                                'Siap ditransfer',
                                style: context.adminText.small,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AdminSpace.x2),
                      _Amount(a.amount),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount(this.amount, {this.plus = false});
  final double amount;
  final bool plus;

  @override
  Widget build(BuildContext context) => Text(
    amount.formatBalance(plus: plus),
    style: context.adminText.bodyStrong.copyWith(
      color: amount < 0 ? context.colors.danger : context.colors.inkHi,
    ),
  );
}

class _AccountDetail extends ConsumerWidget {
  const _AccountDetail({required this.account});

  /// As it was when chosen: by now the list may no longer have it.
  final BalanceAccount account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(ownerBalanceProvider(this.account.owner));
    final account = (
      owner: this.account.owner,
      name: this.account.name,
      phone: this.account.phone,
      amount: balance.value?.amount ?? this.account.amount,
    );
    void record(BalanceKind kind) => showDialog<void>(
      context: context,
      builder: (_) => _RecordDialog(account: account, kind: kind),
    );

    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(account.name, style: context.adminText.h1),
          const SizedBox(height: AdminSpace.x4),
          if (account.owner.driverId case final id?)
            AdminField(label: 'ID kurir', value: id),
          AdminField(label: 'Telepon', value: account.phone),
          AdminField(label: 'Saldo', value: account.amount.formatBalance()),
          Wrap(
            spacing: AdminSpace.x3,
            runSpacing: AdminSpace.x3,
            children: [
              AdminButton(
                label: 'Catat isi saldo',
                icon: Icons.add,
                onPressed: () => record(BalanceKind.topUp),
              ),
              AdminButton(
                label: 'Catat transfer keluar',
                variant: AdminButtonVariant.secondary,
                onPressed: account.amount > 0
                    ? () => record(BalanceKind.payout)
                    : null,
              ),
              AdminButton(
                label: 'Koreksi',
                variant: AdminButtonVariant.secondary,
                onPressed: () => record(BalanceKind.correction),
              ),
            ],
          ),
          Divider(height: AdminSpace.x6, color: context.colors.border),
          Text('100 catatan terakhir', style: context.adminText.label),
          const SizedBox(height: AdminSpace.x2),
          Expanded(
            child: balance.when(
              skipError: true, // keep what we have while it retries
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text(AppException.messageOf(e)),
              data: (view) => view.entries.isEmpty
                  ? Text('Belum ada catatan.', style: context.adminText.small)
                  : ListView.separated(
                      itemCount: view.entries.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: context.colors.border),
                      itemBuilder: (_, i) => _EntryRow(view.entries[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow(this.entry);
  final BalanceEntry entry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AdminSpace.x3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.kind.label, style: context.adminText.bodyStrong),
                SelectableText(
                  [
                    entry.createdAt.toStringFormatted('dd/MM/yyyy HH:mm'),
                    if (entry.orderNumber case final number?) 'Order #$number',
                    // Of a withdrawal it is only our own id; the bank's is under Penarikan.
                    if (entry.reference.isNotEmpty &&
                        entry.kind != BalanceKind.withdrawal &&
                        entry.kind != BalanceKind.withdrawalReturn)
                      'Ref ${entry.reference}',
                    if (entry.note.isNotEmpty) entry.note,
                    if (entry.orderId == null)
                      'oleh ${entry.recordedBy ?? '-'}',
                  ].join(' · '),
                  style: context.adminText.small,
                ),
              ],
            ),
          ),
          const SizedBox(width: AdminSpace.x3),
          _Amount(entry.amount, plus: true),
        ],
      ),
    );
  }
}

class _RecordDialog extends ConsumerStatefulWidget {
  const _RecordDialog({required this.account, required this.kind});
  final BalanceAccount account;
  final BalanceKind kind;

  @override
  ConsumerState<_RecordDialog> createState() => _RecordDialogState();
}

class _RecordDialogState extends ConsumerState<_RecordDialog> {
  // Kept while this is open, so trying again after a lost answer records it once.
  final _id = const Uuid().v4();
  late final _amount = TextEditingController(
    text: widget.kind == BalanceKind.payout
        ? widget.account.amount.toInt().toString()
        : '',
  )..addListener(() => setState(() {}));
  final _reference = TextEditingController();
  final _note = TextEditingController();
  bool _subtract = false;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final correction = widget.kind == BalanceKind.correction;
    final typed = parseRupiah(_amount.text);
    final amount = typed == null || !_subtract ? typed : -typed;

    return FormDialog(
      title: '${widget.kind.label} · ${widget.account.name}',
      // The amount on the button is the last look before it counts.
      confirm: amount == null || amount == 0
          ? null
          : 'Catat ${amount.formatBalance(plus: correction)}',
      onConfirm: () => ref
          .read(balanceRepoProvider)
          .record(
            _id,
            owner: widget.account.owner,
            kind: widget.kind,
            amount: amount!,
            reference: _reference.text,
            note: _note.text,
          ),
      children: [
        Text(switch (widget.kind) {
          BalanceKind.topUp =>
            'Catat hanya setelah uangnya terlihat di rekening Mapalus.',
          BalanceKind.payout =>
            'Transfer dulu dari rekening Mapalus, lalu catat di sini.',
          _ =>
            'Untuk refund dari toko, kembalikan juga komisi atas bagian yang '
                'direfund. Tulis nomor ordernya.',
        }, style: context.adminText.small),
        if (correction)
          AdminSegmented(
            selected: _subtract ? 1 : 0,
            onChanged: (i) => setState(() => _subtract = i == 1),
            segments: const [AdminSegment('Tambah'), AdminSegment('Kurangi')],
          ),
        AdminTextField(
          controller: _amount,
          label: 'Jumlah (Rp)',
          keyboardType: TextInputType.number,
        ),
        if (!correction)
          AdminTextField(controller: _reference, label: 'Nomor referensi bank'),
        AdminTextField(
          controller: _note,
          label: correction ? 'Alasan' : 'Catatan (boleh kosong)',
        ),
      ],
    );
  }
}

/// Whole rupiah, with or without dots between the thousands. Null if it could mean anything else.
double? parseRupiah(String text) {
  final trimmed = text.trim();
  return RegExp(r'^(\d+|\d{1,3}(\.\d{3})+)$').hasMatch(trimmed)
      ? double.parse(trimmed.replaceAll('.', ''))
      : null;
}

/// The customer did not pay: Mapalus bears it, so the courier gets the cut and the ongkir back.
class CloseUnpaidDialog extends ConsumerStatefulWidget {
  const CloseUnpaidDialog({super.key, required this.order});
  final OrderApp order;

  @override
  ConsumerState<CloseUnpaidDialog> createState() => _CloseUnpaidDialogState();
}

class _CloseUnpaidDialogState extends ConsumerState<CloseUnpaidDialog> {
  final _reason = TextEditingController(text: 'Pemesan tidak membayar');

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final cut = order.courierCut;
    return FormDialog(
      title: 'Pelanggan tidak membayar · ${order.partnerName}',
      confirm: 'Tutup order',
      onConfirm: () =>
          ref.read(orderRepoProvider).closeUnpaid(order.id, _reason.text),
      children: [
        Text(
          'Tanyakan dulu ke pelanggan. Order dibatalkan dan tidak bisa dibuka '
          'lagi. ${cut == null ? 'Saldo tidak berubah, karena order ini tidak memotong saldo kurir.' : 'Kurir ${order.driverName} menerima '
                    '${(cut + order.deliveryFee).formatBalance()}, toko tetap '
                    'menerima uangnya, dan Mapalus menanggungnya.'}',
          style: context.adminText.small,
        ),
        AdminTextField(
          controller: _reason,
          label: 'Alasan (terlihat oleh pelanggan)',
        ),
      ],
    );
  }
}

/// A decision with one line to fill in: a bank reference, or a reason.
class AskDialog extends StatefulWidget {
  const AskDialog({
    super.key,
    required this.title,
    required this.text,
    required this.label,
    required this.confirm,
    required this.onConfirm,
  });

  final String title;
  final String text;
  final String label;
  final String confirm;
  final Future<void> Function(String answer) onConfirm;

  @override
  State<AskDialog> createState() => _AskDialogState();
}

class _AskDialogState extends State<AskDialog> {
  final _answer = TextEditingController();

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FormDialog(
    title: widget.title,
    confirm: widget.confirm,
    onConfirm: () => widget.onConfirm(_answer.text),
    children: [
      Text(widget.text, style: context.adminText.small),
      AdminTextField(controller: _answer, label: widget.label),
    ],
  );
}

/// Stays open and says why when it fails.
class FormDialog extends StatefulWidget {
  const FormDialog({
    super.key,
    required this.title,
    required this.children,
    required this.confirm,
    required this.onConfirm,
  });

  final String title;
  final List<Widget> children;

  /// The button's label, or null while the form is not complete.
  final String? confirm;
  final Future<void> Function() onConfirm;

  @override
  State<FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<FormDialog> {
  bool _busy = false;
  String? _error;

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onConfirm();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = AppException.messageOf(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: SizedBox(
        width: 460,
        child: AdminCard(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AdminSpace.x4,
              children: [
                Text(widget.title, style: context.adminText.h2),
                ...widget.children,
                if (_error case final error?)
                  Text(
                    error,
                    style: context.adminText.body.copyWith(
                      color: context.colors.danger,
                    ),
                  ),
                AdminButton(
                  label: _busy ? 'Menyimpan…' : widget.confirm ?? 'Isi jumlah',
                  onPressed: _busy || widget.confirm == null ? null : _run,
                ),
                AdminButton(
                  label: 'Batal',
                  variant: AdminButtonVariant.secondary,
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Settings extends ConsumerStatefulWidget {
  const _Settings();

  @override
  ConsumerState<_Settings> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<_Settings> {
  final _fee = TextEditingController();
  final _percent = TextEditingController();
  final _bank = TextEditingController();
  final _number = TextEditingController();
  final _owner = TextEditingController();
  bool _active = false;
  bool _loaded = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _fee.dispose();
    _percent.dispose();
    _bank.dispose();
    _number.dispose();
    _owner.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final now = await ref.read(appRepoProvider).getBalanceSettings();
      if (!mounted) return;
      setState(() {
        _active = now.active;
        _fee.text = now.serviceFee.toInt().toString();
        _percent.text = now.commissionPercent;
        _bank.text = now.bank;
        _number.text = now.accountNumber;
        _owner.text = now.accountOwner;
        _loaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _error = AppException.messageOf(e));
    }
  }

  Future<void> _save() async {
    final fee = parseRupiah(_fee.text);
    final percent = double.tryParse(_percent.text.trim().replaceAll(',', '.'));
    if (fee == null || percent == null || !(percent >= 0 && percent <= 100)) {
      setState(() => _error = 'Isi biaya layanan dan komisi dengan angka');
      return;
    }
    final settings = BalanceSettings(
      active: _active,
      serviceFee: fee,
      commissionRate: percent / 100,
      bank: _bank.text.trim(),
      accountNumber: plainAccountNumber(_number.text),
      accountOwner: _owner.text.trim(),
    );
    // Without an account couriers cannot fill their balance, and without a balance they cannot take orders.
    final problem = _active && !settings.canTopUp
        ? 'Lengkapi rekening untuk isi saldo'
        : bankAccountProblem(
            settings.bank,
            settings.accountNumber,
            settings.accountOwner,
          );
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final saved = await tryOrTell(
      context,
      () => ref.read(appRepoProvider).setBalanceSettings(settings),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pengaturan tersimpan')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Center(
        child: _error == null
            ? const CircularProgressIndicator()
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, style: context.adminText.body),
                  const SizedBox(height: AdminSpace.x4),
                  AdminButton(label: 'Coba lagi', onPressed: _load),
                ],
              ),
      );
    }
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: AdminCard(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AdminSpace.x4,
              children: [
                Text('Saldo dan biaya', style: context.adminText.h2),
                Text(
                  'Berlaku untuk order baru. Order yang sudah dibuat memakai nilai '
                  'saat dibuat. Sebelum menyalakan: semua pelanggan harus sudah '
                  'memakai versi aplikasi yang mengenal biaya layanan, dan kurir '
                  'harus sudah isi saldo. Tanpa saldo, kurir tidak bisa mengambil '
                  'order.',
                  style: context.adminText.small,
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Pakai saldo, biaya layanan dan komisi',
                        style: context.adminText.body,
                      ),
                    ),
                    Switch(
                      value: _active,
                      onChanged: (v) => setState(() => _active = v),
                    ),
                  ],
                ),
                AdminTextField(
                  controller: _fee,
                  label: 'Biaya layanan per order, dibayar pelanggan (Rp)',
                  keyboardType: TextInputType.number,
                ),
                AdminTextField(
                  controller: _percent,
                  label: 'Komisi dari harga produk, dibayar toko (%)',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AdminSpace.x2),
                Text('Rekening untuk isi saldo', style: context.adminText.h2),
                Text(
                  'Kurir dan toko melihat rekening ini di aplikasi dan mentransfer '
                  'ke sini. '
                  'Periksa sekali lagi sebelum menyimpan. Begitu diisi, kurir bisa isi '
                  'saldo, juga sebelum saldo dinyalakan.',
                  style: context.adminText.small,
                ),
                AdminTextField(controller: _bank, label: 'Bank'),
                AdminTextField(
                  controller: _number,
                  label: 'Nomor rekening',
                  keyboardType: TextInputType.number,
                ),
                AdminTextField(
                  controller: _owner,
                  label: 'Nama pemilik rekening',
                ),
                if (_error case final error?)
                  Text(
                    error,
                    style: context.adminText.body.copyWith(
                      color: context.colors.danger,
                    ),
                  ),
                AdminButton(
                  label: _saving ? 'Menyimpan…' : 'Simpan',
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
