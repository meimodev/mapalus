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
                  const StepHeading('Lokasi pengantaran'),
                  SizedBox(height: 4.h),
                  _ChoiceRow(
                    icon: Icons.location_on_outlined,
                    label: hasLocation
                        ? state!.deliveryLocation!.place
                        : 'Pilih lokasi pengantaran',
                    muted: !hasLocation,
                    trailing: const _Chevron(),
                    onTap: () => _chooseLocation(notifier, addresses),
                  ),
                  if (hasLocation) ...[
                    SizedBox(height: 8.h),
                    MField(
                      label: 'Patokan (opsional)',
                      placeholder: 'Misal: pagar biru, sebelah masjid',
                      controller: _landmark,
                      onChanged: notifier.onChangedLandmark,
                    ),
                  ],
                  SizedBox(height: 24.h),
                  const StepHeading('Waktu pengantaran'),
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
                    times: state?.deliveryTimes ?? const [],
                    selected: state?.deliveryTime,
                    onSelected: notifier.onSelectedDeliveryTime,
                  ),
                  SizedBox(height: 24.h),
                  const StepHeading('Pembayaran'),
                  SizedBox(height: 4.h),
                  _ChoiceRow(
                    icon: Icons.payments_outlined,
                    label: 'Tunai (bayar di tempat)',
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
    String? error;
    await showMSheet<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (sheetCtx, setSheet) => Padding(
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
                error: error,
              ),
              SizedBox(height: 16.h),
              MButton(
                full: true,
                size: MButtonSize.lg,
                label: 'Pasang voucher',
                onPressed: () async {
                  final code = ctrl.text.trim();
                  if (code.isEmpty) return;
                  final problem = await ref
                      .read(cartProvider.notifier)
                      .applyVoucherCode(code);
                  if (!sheetCtx.mounted) return;
                  if (problem != null) {
                    setSheet(() => error = problem);
                    return;
                  }
                  Navigator.of(sheetCtx).pop();
                },
              ),
            ],
          ),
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
        borderRadius: BorderRadius.circular(999.r),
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
              color: active ? BaseColor.brand : BaseColor.transparent,
              borderRadius: BorderRadius.circular(999.r),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: BaseTypography.bodyStrong.copyWith(
                  color: active ? BaseColor.onBrand : BaseColor.ink,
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
    required this.times,
    required this.selected,
    required this.onSelected,
  });

  final int mode;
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
            ? 'Driver akan dikirim segera'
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
                    ? 'Penuh'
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
  Widget build(BuildContext context) =>
      Icon(Icons.chevron_right_rounded, size: 20.sp, color: BaseColor.inkLo);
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
                decoration: BoxDecoration(
                  color: chosen ? BaseColor.brandSoft : BaseColor.surface,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 20.sp,
                  color: muted ? BaseColor.inkLo : BaseColor.brand,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: BaseTypography.bodyMedium.copyWith(
                        color: muted ? BaseColor.inkLo : BaseColor.inkHi,
                      ),
                    ),
                    if (detail case final text?)
                      Text(text, style: BaseTypography.small),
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
                  color: chosen ? BaseColor.brand : BaseColor.inkLo,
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
            style: BaseTypography.body.copyWith(
              color: muted ? BaseColor.inkLo : BaseColor.ink,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Text(
          value,
          style: BaseTypography.bodyStrong.copyWith(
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
