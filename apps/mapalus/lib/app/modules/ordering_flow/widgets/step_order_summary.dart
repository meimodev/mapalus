import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/account_settings/widgets/profil_widgets.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Order summary — Mapalus Revamp `screens-flows.jsx` ScrPayment +
/// `screens-extras.jsx` delivery toggle + 4-slot schedule grid.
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

  // Kept when the customer comes back to this step.
  final _landmark = TextEditingController();

  @override
  void initState() {
    super.initState();
    _landmark.text =
        ref.read(orderSummaryProvider).value?.deliveryLocation?.detail ?? '';
  }

  @override
  void dispose() {
    _landmark.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(orderSummaryProvider);
    final state = summaryAsync.value;
    final notifier = ref.read(orderSummaryProvider.notifier);
    final cart = ref.watch(cartProvider);
    final userId = ref.watch(currentUserProvider.select((user) => user?.id));
    final addresses = userId == null
        ? const <SavedAddress>[]
        : ref.watch(userAddressesProvider(userId)).value ?? const [];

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
    final total = state != null ? state.total(cart) : productPrice;
    final hasLocation = state?.deliveryLocation != null;
    final hasDeliveryTime = state?.deliveryTime != null;
    final hasPayment = state?.paymentMethod != null;
    final canOrder = hasLocation && hasDeliveryTime && hasPayment;

    return LoadingWrapper(
      loading: summaryAsync.isLoading,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      MCircleBack(onTap: widget.onBack),
                      SizedBox(width: 12.w),
                      Text('Pengiriman & Bayar', style: BaseTypography.h2),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  const MSectionHeader(
                    label: 'Lokasi pengantaran',
                    padding: EdgeInsets.zero,
                  ),
                  SizedBox(height: 8.h),
                  MCard(
                    onTap: () => _chooseLocation(notifier, addresses),
                    child: Row(
                      children: [
                        Container(
                          width: 40.w,
                          height: 40.w,
                          decoration: BoxDecoration(
                            color: BaseColor.brandSoft,
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.location_on_outlined,
                            size: 20,
                            color: BaseColor.brand,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Text(
                            hasLocation
                                ? state!.deliveryLocation!.place
                                : 'Pilih lokasi pengantaran',
                            style: BaseTypography.bodyMedium.copyWith(
                              color: hasLocation
                                  ? BaseColor.inkHi
                                  : BaseColor.inkLo,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: BaseColor.inkLo,
                        ),
                      ],
                    ),
                  ),
                  if (hasLocation) ...[
                    SizedBox(height: 12.h),
                    MField(
                      label: 'Patokan (opsional)',
                      placeholder: 'Misal: pagar biru, sebelah masjid',
                      controller: _landmark,
                      onChanged: notifier.onChangedLandmark,
                    ),
                  ],
                  SizedBox(height: 20.h),
                  const MSectionHeader(
                    label: 'Waktu pengantaran',
                    padding: EdgeInsets.zero,
                  ),
                  SizedBox(height: 8.h),
                  _DeliveryToggle(
                    mode: deliveryMode,
                    onChanged: (m) {
                      if (m == deliveryMode) return;
                      setState(() => _deliveryMode = m);
                      notifier.onDeliveryTab(now: m == 0);
                    },
                  ),
                  SizedBox(height: 12.h),
                  _DeliveryTimeBlock(
                    mode: deliveryMode,
                    times: state?.deliveryTimes ?? const [],
                    selected: state?.deliveryTime,
                    partner: state?.partner,
                    onSelected: notifier.onSelectedDeliveryTime,
                  ),
                  SizedBox(height: 20.h),
                  const MSectionHeader(
                    label: 'Metode pembayaran',
                    padding: EdgeInsets.zero,
                  ),
                  SizedBox(height: 8.h),
                  _PaymentMethodSelector(
                    selected: state?.paymentMethod,
                    onSelected: notifier.onSelectedPayment,
                  ),
                  SizedBox(height: 20.h),
                  const MSectionHeader(
                    label: 'Voucher',
                    padding: EdgeInsets.zero,
                  ),
                  SizedBox(height: 8.h),
                  MCard(
                    onTap: _openVoucherSheet,
                    child: Row(
                      children: [
                        Container(
                          width: 40.w,
                          height: 40.w,
                          decoration: BoxDecoration(
                            color: BaseColor.brandSoft,
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.local_offer_outlined,
                            size: 20,
                            color: BaseColor.brand,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Text(
                            cart.voucher != null
                                ? '${cart.voucher!.code} '
                                      '(-${cart.voucherDiscount.formatNumberToCurrency()})'
                                : 'Pilih voucher',
                            style: BaseTypography.bodyMedium.copyWith(
                              color: cart.voucher != null
                                  ? BaseColor.brand
                                  : BaseColor.inkLo,
                            ),
                          ),
                        ),
                        if (cart.voucher != null)
                          GestureDetector(
                            onTap: () =>
                                ref.read(cartProvider.notifier).removeVoucher(),
                            behavior: HitTestBehavior.opaque,
                            child: Text(
                              'Lepas',
                              style: BaseTypography.bodyStrong.copyWith(
                                color: BaseColor.brand,
                                fontSize: 13.sp,
                              ),
                            ),
                          )
                        else
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: BaseColor.inkLo,
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: 24.h),
                  const MSectionHeader(
                    label: 'Ringkasan biaya',
                    padding: EdgeInsets.zero,
                  ),
                  SizedBox(height: 12.h),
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
                  if (discountedValue > 0)
                    _PriceRow(
                      label: 'Diskon voucher',
                      value: '-${discountedValue.formatNumberToCurrency()}',
                      brandTone: true,
                    ),
                  SizedBox(height: 8.h),
                  Container(height: 1, color: BaseColor.border),
                  SizedBox(height: 8.h),
                  _PriceRow(
                    label: 'Total',
                    value: hasLocation ? total.formatNumberToCurrency() : '-',
                    isTotal: true,
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 12.h),
            decoration: const BoxDecoration(
              color: BaseColor.canvas,
              border: Border(top: BorderSide(color: BaseColor.border)),
            ),
            child: SafeArea(
              top: false,
              child: MButton(
                full: true,
                size: MButtonSize.lg,
                label: !hasLocation
                    ? 'Pilih lokasi dulu'
                    : !hasDeliveryTime
                    ? 'Pilih waktu dulu'
                    : 'Pesan sekarang',
                onPressed: canOrder ? widget.onNext : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A saved address, or a point on the map. Straight to the map when nothing is saved.
  Future<void> _chooseLocation(
    OrderSummaryNotifier notifier,
    List<SavedAddress> addresses,
  ) async {
    SavedAddress? address;
    if (addresses.isNotEmpty) {
      final choice = await showMSheet<(SavedAddress?,)>(
        context: context,
        builder: (_) => _AddressSheet(addresses: addresses),
      );
      if (choice == null || !mounted) return;
      address = choice.$1;
    }
    if (address?.location case final saved?) {
      _setLocation(notifier, saved);
      return;
    }

    final point = await Navigator.of(context).push<Location>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          initialLocation: address != null
              ? null
              : ref.read(orderSummaryProvider).value?.deliveryLocation,
        ),
      ),
    );
    if (point == null || !mounted) return;
    if (address == null) {
      _setLocation(notifier, point);
      return;
    }

    final located = address.copyWith(lat: point.latitude, lng: point.longitude);
    _setLocation(notifier, located.location!);
    // Kept with the address, so the map is needed only once.
    final repo = ref.read(addressRepoProvider);
    final saved = await tryOrTell(context, () => repo.save(located));
    if (saved && mounted) ref.invalidate(userAddressesProvider);
  }

  void _setLocation(OrderSummaryNotifier notifier, Location location) {
    notifier.onSelectedDeliveryLocation(location);
    _landmark.text = location.detail;
  }

  void _openVoucherSheet() async {
    final ctrl = TextEditingController();
    await showMSheet<void>(
      context: context,
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20.w,
          0,
          20.w,
          MediaQuery.of(sheetCtx).viewInsets.bottom + 24.h,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MSheetHeader(title: 'Pakai voucher'),
            MField(
              label: 'Kode voucher',
              placeholder: 'Misal: HEMAT10',
              controller: ctrl,
              autofocus: true,
            ),
            SizedBox(height: 16.h),
            MButton(
              full: true,
              size: MButtonSize.lg,
              label: 'Pasang voucher',
              onPressed: () async {
                final code = ctrl.text.trim();
                if (code.isEmpty) return;
                final error = await ref
                    .read(cartProvider.notifier)
                    .applyVoucherCode(code);
                if (!sheetCtx.mounted) return;
                if (error != null) {
                  ScaffoldMessenger.of(sheetCtx).showSnackBar(
                    SnackBar(
                      content: Text(error, style: BaseTypography.small),
                      backgroundColor: BaseColor.danger,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  return;
                }
                Navigator.of(sheetCtx).pop();
              },
            ),
          ],
        ),
      ),
    );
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

class _DeliveryToggle extends StatelessWidget {
  const _DeliveryToggle({required this.mode, required this.onChanged});

  final int mode;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: BaseColor.surfaceAlt,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: BaseColor.border),
      ),
      child: Row(
        children: [
          _seg(
            label: 'Antar sekarang',
            active: mode == 0,
            onTap: () => onChanged(0),
          ),
          _seg(
            label: 'Antar nanti',
            active: mode == 1,
            onTap: () => onChanged(1),
          ),
        ],
      ),
    );
  }

  Widget _seg({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 40.h,
          decoration: BoxDecoration(
            color: active ? BaseColor.canvas : BaseColor.transparent,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(
              color: active ? BaseColor.borderStrong : BaseColor.transparent,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: BaseTypography.bodyStrong.copyWith(
              color: active ? BaseColor.inkHi : BaseColor.inkLo,
              fontSize: 13.sp,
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
    required this.times,
    required this.selected,
    required this.partner,
    required this.onSelected,
  });

  final int mode;
  final List<DeliveryTime> times;
  final DeliveryTime? selected;
  final Partner? partner;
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
      return MCard(
        onTap: nowSlot == null || !available
            ? null
            : () => onSelected(nowSlot, 'Sekarang'),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: BaseColor.successSoft,
                borderRadius: BorderRadius.circular(10.r),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.bolt_rounded,
                color: BaseColor.success,
                size: 20,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Antar sekarang', style: BaseTypography.bodyStrong),
                  SizedBox(height: 2.h),
                  Text(
                    available
                        ? 'Driver akan dikirim segera'
                        : 'Belum tersedia saat ini',
                    style: BaseTypography.caption,
                  ),
                ],
              ),
            ),
            if (available && selected?.id == nowSlot?.id)
              const Icon(
                Icons.check_circle_rounded,
                color: BaseColor.brand,
                size: 22,
              ),
          ],
        ),
      );
    }

    final scheduled =
        times.where((t) => t.name != DeliveryTimeName.now).toList()
          ..sort((a, b) => a.start.hour.compareTo(b.start.hour));

    if (scheduled.isEmpty) {
      return MCard(
        child: Text('Tidak ada jadwal tersedia', style: BaseTypography.caption),
      );
    }

    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8.h,
        crossAxisSpacing: 8.w,
        mainAxisExtent: 92.h,
      ),
      children: [for (final slot in scheduled) _scheduleTile(now, slot)],
    );
  }

  Widget _scheduleTile(DateTime now, DeliveryTime slot) {
    // Passed slots are no longer closed — they roll to their next occurrence
    // (tomorrow). Only a full/unavailable slot is closed.
    final closed = !slot.available;
    final tomorrow = slot.fallsTomorrow(now);
    final active = selected?.id == slot.id;
    final fg = closed
        ? BaseColor.inkDim
        : active
        ? BaseColor.brand
        : BaseColor.inkHi;
    final bg = active ? BaseColor.brandSoft : BaseColor.surfaceAlt;
    final border = active ? BaseColor.brand : BaseColor.border;

    return GestureDetector(
      onTap: closed ? null : () => onSelected(slot, slot.name.translate),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: border, width: active ? 1.5 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              slot.name.translate,
              style: BaseTypography.bodyStrong.copyWith(color: fg),
            ),
            SizedBox(height: 2.h),
            Text(
              slot.window,
              style: BaseTypography.caption.copyWith(
                color: closed ? BaseColor.inkDim : BaseColor.inkLo,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              closed
                  ? 'Penuh'
                  : '${tomorrow ? 'Besok' : 'Hari ini'} · Tersedia',
              style: BaseTypography.caption.copyWith(
                color: closed ? BaseColor.inkDim : BaseColor.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentMethodSelector extends StatelessWidget {
  const _PaymentMethodSelector({
    required this.selected,
    required this.onSelected,
  });

  final PaymentMethod? selected;
  final void Function(PaymentMethod method, String label) onSelected;

  @override
  Widget build(BuildContext context) {
    return MCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _PaymentOption(
            icon: Icons.payments_outlined,
            label: 'Tunai (bayar di tempat)',
            active: selected == PaymentMethod.cash,
            onTap: () => onSelected(PaymentMethod.cash, 'Cash'),
            showBorder: false,
          ),
        ],
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    required this.showBorder,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        decoration: BoxDecoration(
          border: showBorder
              ? const Border(bottom: BorderSide(color: BaseColor.border))
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18.sp,
              color: active ? BaseColor.brand : BaseColor.inkLo,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                label,
                style: BaseTypography.bodyMedium.copyWith(
                  color: active ? BaseColor.brand : BaseColor.inkHi,
                ),
              ),
            ),
            Icon(
              active
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: 20.sp,
              color: active ? BaseColor.brand : BaseColor.inkLo,
            ),
          ],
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
    this.isTotal = false,
  });

  final String label;
  final String value;
  final bool muted;
  final bool brandTone;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: isTotal
                ? BaseTypography.bodyStrong
                : BaseTypography.body.copyWith(
                    color: muted ? BaseColor.inkLo : BaseColor.ink,
                  ),
          ),
          Text(
            value,
            style: (isTotal ? BaseTypography.h3 : BaseTypography.bodyStrong)
                .copyWith(
                  color: brandTone
                      ? BaseColor.brand
                      : muted
                      ? BaseColor.inkLo
                      : BaseColor.inkHi,
                ),
          ),
        ],
      ),
    );
  }
}
