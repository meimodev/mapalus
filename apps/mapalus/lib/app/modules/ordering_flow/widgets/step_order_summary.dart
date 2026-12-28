import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/account_settings/widgets/profil_widgets.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/step_frame.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Where to, when, how to pay, and what it comes to.
class StepOrderSummary extends ConsumerStatefulWidget {
  const StepOrderSummary({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  final VoidCallback onNext;
  final VoidCallback onBack;

  @override
  ConsumerState<StepOrderSummary> createState() => StepOrderSummaryState();
}

class StepOrderSummaryState extends ConsumerState<StepOrderSummary> {
  // 0 = Antar sekarang (on-demand), 1 = Antar nanti (scheduled).
  // Null until the summary loads so the default can react to slot availability.
  int? _deliveryMode;

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(orderSummaryProvider);
    final state = summaryAsync.value;
    final notifier = ref.read(orderSummaryProvider.notifier);
    final cart = ref.watch(cartProvider);

    if (summaryAsync.hasError && !summaryAsync.isLoading) {
      return Center(
        child: MEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Gagal memuat',
          subtitle: AppException.messageOf(summaryAsync.error!),
          actionLabel: 'Coba lagi',
          onAction: () => ref.invalidate(orderSummaryProvider),
        ),
      );
    }

    // Smart default: open the scheduled tab if the now-slot is unavailable or an
    // existing selection is a scheduled slot; otherwise open Antar sekarang.
    if (_deliveryMode == null && state != null) {
      final nowAvailable = state.deliveryTimes.any(
        (t) => t.isNow && t.available,
      );
      final scheduledSelected =
          state.deliveryTime != null && !state.deliveryTime!.isNow;
      _deliveryMode = scheduledSelected ? 1 : (nowAvailable ? 0 : 1);
    }
    final deliveryMode = _deliveryMode ?? 0;

    // Products/voucher derive from the cart (single source of truth); ongkir
    // derives from the chosen location + live basket weight.
    final productPrice = cart.productPrice;
    final deliveryFee = state?.deliveryFee(cart) ?? 0;
    final deliveryDiscount = state?.deliveryDiscount(cart) ?? 0;
    final discountedValue = cart.voucherDiscount;
    final serviceFee = state?.serviceFee ?? 0;
    final total = state != null ? state.total(cart) : productPrice;
    final hasLocation = state?.deliveryLocation != null;
    final hasDeliveryTime = state?.deliveryTime != null;
    final hasPayment = state?.paymentMethod != null;
    final canOrder = hasLocation && hasDeliveryTime && hasPayment;

    return LoadingWrapper(
      loading: summaryAsync.isLoading,
      child: Column(
        children: [
          StepHeader(
            title: 'Pengiriman & Bayar',
            shopName: state?.partner?.name,
            onBack: widget.onBack,
          ),
          SizedBox(height: 8.h),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 24.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const StepHeading('Pengantaran'),
                  SizedBox(height: 4.h),
                  const DeliveryLocationRow(),
                  SizedBox(height: 10.h),
                  _DeliveryToggle(
                    mode: deliveryMode,
                    onChanged: (m) {
                      if (m == deliveryMode) return;
                      setState(() => _deliveryMode = m);
                      notifier.onDeliveryTab(now: m == 0);
                    },
                  ),
                  SizedBox(height: 4.h),
                  _DeliveryTimeBlock(
                    mode: deliveryMode,
                    shop: state?.partner,
                    times: state?.deliveryTimes ?? const [],
                    selected: state?.deliveryTime,
                    onSelected: notifier.onSelectedDeliveryTime,
                  ),
                  SizedBox(height: 24.h),
                  const StepHeading('Pembayaran'),
                  SizedBox(height: 4.h),
                  _ChoiceRow(
                    icon: Icons.payments_outlined,
                    label: 'Bayar ke kurir',
                    detail: 'Tunai atau transfer',
                    selected: state?.paymentMethod == PaymentMethod.cash,
                    onTap: () =>
                        notifier.onSelectedPayment(PaymentMethod.cash, 'Cash'),
                  ),
                  _ChoiceRow(
                    icon: Icons.local_offer_outlined,
                    label: cart.voucher?.code ?? 'Pilih voucher',
                    detail: cart.voucher == null
                        ? null
                        : '-${discountedValue.formatNumberToCurrency()}',
                    muted: cart.voucher == null,
                    trailing: cart.voucher == null
                        ? const _Chevron()
                        : TextButton(
                            onPressed: ref
                                .read(cartProvider.notifier)
                                .removeVoucher,
                            child: const Text('Lepas'),
                          ),
                    onTap: _openVoucherSheet,
                  ),
                  SizedBox(height: 24.h),
                  const StepHeading('Ringkasan biaya'),
                  SizedBox(height: 10.h),
                  _PriceRow(
                    label: 'Harga produk',
                    value: productPrice.formatNumberToCurrency(),
                  ),
                  _PriceRow(
                    label: 'Ongkos kirim',
                    value: hasLocation
                        ? deliveryFee.formatNumberToCurrency()
                        : 'Pilih lokasi',
                    muted: !hasLocation,
                  ),
                  if (deliveryDiscount > 0)
                    _PriceRow(
                      label: 'Diskon waktu antar',
                      value: '-${deliveryDiscount.formatNumberToCurrency()}',
                      brandTone: true,
                    ),
                  if (serviceFee > 0)
                    _PriceRow(
                      label: 'Biaya layanan',
                      value: serviceFee.formatNumberToCurrency(),
                    ),
                  if (discountedValue > 0)
                    _PriceRow(
                      label: 'Diskon voucher',
                      value: '-${discountedValue.formatNumberToCurrency()}',
                      brandTone: true,
                    ),
                ],
              ),
            ),
          ),
          StepFooter(
            label: 'Total',
            amount: hasLocation ? total.formatNumberToCurrency() : '-',
            button: !hasLocation
                ? 'Pilih lokasi dulu'
                : !hasDeliveryTime
                ? 'Pilih waktu dulu'
                : 'Pesan sekarang',
            onNext: canOrder ? widget.onNext : null,
          ),
        ],
      ),
    );
  }

  void _openVoucherSheet() {
    // Profil keeps the list alive, and an order may have used or returned a voucher since.
    ref.invalidate(userVouchersProvider);
    showMSheet<void>(context: context, builder: (_) => const _VoucherSheet());
  }
}

/// Where the order goes. A tap offers the saved addresses and the map.
class DeliveryLocationRow extends ConsumerWidget {
  const DeliveryLocationRow({super.key, this.compact = false});

  /// One line under its own label, for the top of a screen.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(deliveryLocationProvider);
    final userId = ref.watch(currentUserProvider.select((user) => user?.id));
    final addresses = userId == null
        ? const <SavedAddress>[]
        : ref.watch(userAddressesProvider(userId)).value ?? const [];
    final label = location?.place ?? 'Pilih lokasi pengantaran';
    if (compact) {
      // Without an answer from the phone, the customer is asked to pick.
      final me = ref.watch(myLocationProvider);
      final locating = location == null && (me.isLoading || me.value != null);
      return Semantics(
        button: true,
        child: InkWell(
          onTap: () => _choose(context, ref, addresses),
          borderRadius: BorderRadius.circular(8.r),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 4.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Lokasi pengantaran', style: context.text.small),
                Row(
                  children: [
                    if (locating) ...[
                      MLoading(size: 24.w),
                      SizedBox(width: 6.w),
                    ],
                    Flexible(
                      child: Text(
                        locating ? 'Mencari lokasimu...' : label,
                        style: context.text.bodyStrong,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20.sp,
                      color: context.colors.brand,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }
    return _ChoiceRow(
      icon: Icons.location_on_outlined,
      label: label,
      detail: location == null || location.detail.isEmpty
          ? null
          : location.detail,
      muted: location == null,
      trailing: const _Chevron(),
      onTap: () => _choose(context, ref, addresses),
    );
  }

  /// A saved address, or a point on the map. Straight to the map when nothing is saved.
  Future<void> _choose(
    BuildContext context,
    WidgetRef ref,
    List<SavedAddress> addresses,
  ) async {
    SavedAddress? address;
    if (addresses.isNotEmpty) {
      final choice = await showMSheet<(SavedAddress?,)>(
        context: context,
        builder: (_) => _AddressSheet(addresses: addresses),
      );
      if (choice == null || !context.mounted) return;
      address = choice.$1;
    }
    final notifier = ref.read(deliveryLocationProvider.notifier);
    if (address?.location case final saved?) {
      notifier.pick(saved);
      return;
    }

    final current = ref.read(deliveryLocationProvider);
    final point = await Navigator.of(context).push<Location>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          initialLocation: address != null ? null : current,
          landmark: address?.detail ?? current?.detail ?? '',
        ),
      ),
    );
    if (point == null || !context.mounted) return;
    if (address == null) {
      notifier.pick(point);
      return;
    }

    final located = address.copyWith(
      lat: point.latitude,
      lng: point.longitude,
      detail: point.detail,
    );
    notifier.pick(located.location!);
    // Kept with the address, so the map is needed only once.
    final repo = ref.read(addressRepoProvider);
    final saved = await tryOrTell(context, () => repo.save(located));
    if (saved && context.mounted) ref.invalidate(userAddressesProvider);
  }
}

class _AddressSheet extends StatelessWidget {
  const _AddressSheet({required this.addresses});

  final List<SavedAddress> addresses;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 24.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const MSheetHeader(title: 'Antar ke mana?'),
          ProfilGroup(
            children: [
              for (final address in [
                ...addresses.where((a) => a.isPrimary),
                ...addresses.where((a) => !a.isPrimary),
              ])
                ProfilRow(
                  icon: Icons.location_on_rounded,
                  label: address.label,
                  detail: address.location == null
                      ? '${address.address}\nBelum ada titik peta. '
                            'Tandai sekali di peta untuk menghitung ongkir.'
                      : address.address,
                  onTap: () => Navigator.of(context).pop((address,)),
                ),
              ProfilRow(
                icon: Icons.map_rounded,
                label: 'Pilih di peta',
                onTap: () =>
                    Navigator.of(context).pop(const (null as SavedAddress?,)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The vouchers this customer can still use, the largest saving on this basket first, and a
/// field for a code.
class _VoucherSheet extends ConsumerStatefulWidget {
  const _VoucherSheet();

  @override
  ConsumerState<_VoucherSheet> createState() => _VoucherSheetState();
}

class _VoucherSheetState extends ConsumerState<_VoucherSheet> {
  final _code = TextEditingController();
  String? _error;
  bool _applying = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _apply(String code) async {
    if (_applying) return;
    setState(() {
      _applying = true;
      _error = null;
    });
    final problem = await ref
        .read(cartProvider.notifier)
        .applyVoucherCode(code);
    if (!mounted) return;
    if (problem == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _applying = false;
      _error = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(currentUserProvider.select((user) => user?.id));
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24.h,
      ),
      child: Column(
        children: [
          const MSheetHeader(title: 'Pakai voucher'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MField(
                  label: 'Punya kode voucher?',
                  placeholder: 'Misal: HEMAT10',
                  controller: _code,
                  error: _error,
                  onSubmitted: _apply,
                  trailing: TextButton(
                    onPressed: _applying ? null : () => _apply(_code.text),
                    child: const Text('Pasang'),
                  ),
                ),
                if (userId != null) ...[
                  SizedBox(height: 24.h),
                  const StepHeading('Voucher untukmu'),
                  SizedBox(height: 4.h),
                  _vouchers(ref.watch(userVouchersProvider(userId))),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _vouchers(AsyncValue<List<Voucher>> vouchers) {
    final list = vouchers.value;
    if (list == null || list.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: Text(
          vouchers.hasError
              ? 'Daftar voucher gagal dimuat. Kode masih bisa dipasang di atas.'
              : list == null
              ? 'Memuat voucher...'
              : 'Belum ada voucher yang bisa dipakai.',
          style: context.text.body.copyWith(color: context.colors.inkLo),
        ),
      );
    }

    final cart = ref.watch(cartProvider);
    final subtotal = cart.productPrice;
    // Those below their minimum order take nothing off: they come last, the nearest first.
    final sorted = [...list]
      ..sort((a, b) {
        final bySaving = b
            .discountOn(subtotal)
            .compareTo(a.discountOn(subtotal));
        return bySaving != 0
            ? bySaving
            : a.minimumOrder.compareTo(b.minimumOrder);
      });
    return Column(
      children: [
        for (final voucher in sorted) _row(voucher, subtotal, cart.voucher),
      ],
    );
  }

  Widget _row(Voucher voucher, double subtotal, Voucher? chosen) {
    final missing = voucher.minimumOrder - subtotal;
    final usable = missing <= 0;
    return _ChoiceRow(
      icon: Icons.local_offer_outlined,
      label: voucher.title,
      detail: [
        voucher.code,
        if (voucher.expiresAt != null) ' · ${voucher.expiry}',
        if (!usable) '\nBelanja ${missing.formatNumberToCurrency()} lagi',
      ].join(),
      muted: !usable,
      selected: voucher.code == chosen?.code,
      trailing: usable
          ? Text(
              '-${voucher.discountOn(subtotal).formatNumberToCurrency()}',
              style: context.text.bodyStrong.tabular.copyWith(
                color: context.colors.brandInk,
              ),
            )
          : null,
      onTap: usable ? () => _apply(voucher.code) : null,
    );
  }
}

class _DeliveryToggle extends StatelessWidget {
  const _DeliveryToggle({required this.mode, required this.onChanged});

  final int mode;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(999.r),
        border: Border.all(color: context.colors.border),
      ),
      child: Row(
        children: [
          _seg(
            context,
            label: 'Antar sekarang',
            active: mode == 0,
            onTap: () => onChanged(0),
          ),
          _seg(
            context,
            label: 'Antar nanti',
            active: mode == 1,
            onTap: () => onChanged(1),
          ),
        ],
      ),
    );
  }

  Widget _seg(
    BuildContext context, {
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 36.h,
            padding: EdgeInsets.symmetric(horizontal: 12.w),
            decoration: BoxDecoration(
              color: active ? context.colors.brand : Colors.transparent,
              borderRadius: BorderRadius.circular(999.r),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: context.text.bodyStrong.copyWith(
                  color: active ? context.colors.onBrand : context.colors.ink,
                  fontSize: 13.sp,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DeliveryTimeBlock extends StatelessWidget {
  const _DeliveryTimeBlock({
    required this.mode,
    required this.shop,
    required this.times,
    required this.selected,
    required this.onSelected,
  });

  final int mode;
  final Partner? shop;
  final List<DeliveryTime> times;
  final DeliveryTime? selected;
  final void Function(DeliveryTime time, String label) onSelected;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    if (mode == 0) {
      final nowSlot = times
          .where((t) => t.name == DeliveryTimeName.now)
          .cast<DeliveryTime?>()
          .firstWhere((_) => true, orElse: () => null);
      final available = nowSlot?.available ?? false;
      return _ChoiceRow(
        icon: Icons.bolt_rounded,
        label: available
            ? 'Kurir akan dikirim segera'
            : shop != null && !shop!.isOpenAt(now)
            ? shop!.openStatus(now)
            : 'Belum tersedia saat ini',
        muted: !available,
        selected: available && selected?.id == nowSlot?.id,
        onTap: nowSlot == null || !available
            ? null
            : () => onSelected(nowSlot, 'Sekarang'),
      );
    }

    final scheduled =
        times.where((t) => t.name != DeliveryTimeName.now).toList()
          ..sort((a, b) => a.start.hour.compareTo(b.start.hour));

    if (scheduled.isEmpty) {
      return const _ChoiceRow(
        icon: Icons.schedule_rounded,
        label: 'Tidak ada jadwal tersedia',
        muted: true,
      );
    }

    return Column(
      children: [
        for (final slot in scheduled)
          _ChoiceRow(
            icon: Icons.schedule_rounded,
            label: slot.name.translate,
            // A window that has passed today rolls over to tomorrow.
            detail:
                '${!slot.available
                    ? 'Tidak tersedia'
                    : slot.fallsTomorrow(now)
                    ? 'Besok'
                    : 'Hari ini'} · ${slot.window}',
            muted: !slot.available,
            selected: selected?.id == slot.id,
            onTap: slot.available
                ? () => onSelected(slot, slot.name.translate)
                : null,
          ),
      ],
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) => Icon(
    Icons.chevron_right_rounded,
    size: 20.sp,
    color: context.colors.inkLo,
  );
}

/// Something to choose: an icon, what it is, and whether it is chosen.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.icon,
    required this.label,
    this.detail,
    this.muted = false,
    this.selected,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? detail;

  /// Nothing chosen yet, or not to be chosen.
  final bool muted;

  /// Null where the row opens something instead of being chosen itself.
  final bool? selected;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final chosen = selected ?? false;
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 6.h),
          child: Row(
            children: [
              Container(
                width: 40.w,
                height: 40.w,
                decoration: context.colors.tile(
                  fill: chosen ? null : context.colors.surface,
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 20.sp,
                  color: muted ? context.colors.inkLo : context.colors.brand,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: context.text.bodyMedium.copyWith(
                        color: muted
                            ? context.colors.inkLo
                            : context.colors.inkHi,
                      ),
                    ),
                    if (detail case final text?)
                      Text(text, style: context.text.small),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              if (trailing case final widget?)
                widget
              else if (onTap != null)
                Icon(
                  chosen
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_off_rounded,
                  size: 22.sp,
                  color: chosen ? context.colors.brand : context.colors.inkLo,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.value,
    this.muted = false,
    this.brandTone = false,
  });

  final String label;
  final String value;
  final bool muted;
  final bool brandTone;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 8.h),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: context.text.body.copyWith(
              color: muted ? context.colors.inkLo : context.colors.ink,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Text(
          value,
          style: context.text.bodyStrong.tabular.copyWith(
            color: brandTone
                ? context.colors.brandInk
                : muted
                ? context.colors.inkLo
                : context.colors.inkHi,
          ),
        ),
      ],
    ),
  );
}
