import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

class StepOrderSummary extends ConsumerStatefulWidget {
  const StepOrderSummary({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  final VoidCallback onNext;
  final VoidCallback onBack;

  @override
  ConsumerState<StepOrderSummary> createState() =>
      StepOrderSummaryState();
}

class StepOrderSummaryState extends ConsumerState<StepOrderSummary> {
  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(orderSummaryProvider);
    final state = summaryAsync.value;

    final isLoading = summaryAsync.isLoading;
    final notifier = ref.read(orderSummaryProvider.notifier);

    final productPrice = state?.productPrice ?? 0;
    final deliveryFee = state?.deliveryFee ?? 0;
    final discountedValue = state?.discountedValue ?? 0;
    final total = state?.total ?? productPrice + deliveryFee;
    final hasLocation = state?.deliveryLocation != null;
    final hasDeliveryTime = state?.deliveryTime != null;
    final hasPayment = state?.paymentMethod != null;
    final canOrder = hasLocation && hasDeliveryTime && hasPayment;

    return LoadingWrapper(
      loading: isLoading,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                BaseSize.w20,
                BaseSize.h16,
                BaseSize.w20,
                BaseSize.h24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Header ──────────────────────────────────────────────
                  Row(
                    children: [
                      GestureDetector(
                        onTap: widget.onBack,
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: BaseColor.muted,
                          size: 22,
                        ),
                      ),
                      Gap.w12,
                      Text(
                        'Ringkasan Pesanan',
                        style: BaseTypography.heading,
                      ),
                    ],
                  ),

                  Gap.h20,

                  // ── Location Selector ───────────────────────────────────
                  Text('LOKASI PENGANTARAN', style: BaseTypography.label),
                  Gap.h8,
                  _SectionCard(
                    onTap: () => _openLocationPicker(ref, notifier),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: BaseColor.accentSubtle,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.location_on_outlined,
                            size: 20,
                            color: BaseColor.accent,
                          ),
                        ),
                        Gap.w12,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hasLocation
                                    ? state!.deliveryLocation!.place
                                    : 'Pilih lokasi pengantaran',
                                style: hasLocation
                                    ? BaseTypography.bodyMedium
                                    : BaseTypography.bodyMedium.toMuted,
                              ),
                              if (hasLocation)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    'Lat ${state!.deliveryLocation!.latitude.toStringAsFixed(4)} · '
                                    'Lng ${state.deliveryLocation!.longitude.toStringAsFixed(4)}',
                                    style: BaseTypography.small,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: BaseColor.muted,
                        ),
                      ],
                    ),
                  ),

                  Gap.h20,

                  // ── Delivery Time ───────────────────────────────────────
                  Text('WAKTU PENGANTARAN', style: BaseTypography.label),
                  Gap.h8,
                  _DeliveryTimePills(
                    times: state?.deliveryTimes ?? [],
                    selected: state?.deliveryTime,
                    partner: state?.partner,
                    onSelected: notifier.onSelectedDeliveryTime,
                  ),

                  Gap.h20,

                  // ── Payment Method ──────────────────────────────────────
                  Text('METODE PEMBAYARAN', style: BaseTypography.label),
                  Gap.h8,
                  _PaymentMethodSelector(
                    selected: state?.paymentMethod,
                    onSelected: notifier.onSelectedPayment,
                  ),

                  Gap.h20,

                  // ── Voucher ─────────────────────────────────────────────
                  Text('VOUCHER', style: BaseTypography.label),
                  Gap.h8,
                  _SectionCard(
                    onTap: () => _openVoucherDialog(
                      context, ref, notifier,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: BaseColor.successPill,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.local_offer_outlined,
                            size: 20,
                            color: BaseColor.success,
                          ),
                        ),
                        Gap.w12,
                        Expanded(
                          child: Text(
                            state?.voucher != null
                                ? '${state!.voucher!.code} '
                                    '(-${state.voucher!.discount
                                        .formatNumberToCurrency()})'
                                : 'Pilih voucher',
                            style: state?.voucher != null
                                ? BaseTypography.bodyMedium.toSuccess
                                : BaseTypography.bodyMedium.toMuted,
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: BaseColor.muted,
                        ),
                      ],
                    ),
                  ),

                  Gap.h24,

                  // ── Price Breakdown ─────────────────────────────────────
                  Text('RINGKASAN BIAYA', style: BaseTypography.label),
                  Gap.h12,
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
                  if (discountedValue > 0)
                    _PriceRow(
                      label: 'Diskon voucher',
                      value: '-${discountedValue.formatNumberToCurrency()}',
                      isAccent: true,
                      isSuccess: true,
                    ),
                  Gap.h8,
                  Container(
                    height: 1,
                    color: BaseColor.border,
                  ),
                  Gap.h8,
                  _PriceRow(
                    label: 'Total',
                    value: hasLocation ? total.formatNumberToCurrency() : '-',
                    isTotal: true,
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom Button ──────────────────────────────────────────────
          Container(
            padding: EdgeInsets.fromLTRB(
              BaseSize.w20,
              BaseSize.h12,
              BaseSize.w20,
              BaseSize.h12 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: const BoxDecoration(
              color: BaseColor.surface,
              border: Border(
                top: BorderSide(color: BaseColor.border, width: 1),
              ),
            ),
            child: GestureDetector(
              onTap: canOrder ? widget.onNext : null,
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
                decoration: BoxDecoration(
                  color: canOrder ? BaseColor.accent : BaseColor.surface,
                  borderRadius:
                      BorderRadius.circular(BaseSize.radiusMd),
                  border: Border.all(
                    color: canOrder ? BaseColor.accent : BaseColor.border,
                  ),
                ),
                child: Center(
                  child: Text(
                    'Pesan Sekarang',
                    style: BaseTypography.button.copyWith(
                      color: canOrder
                          ? BaseColor.background
                          : BaseColor.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openLocationPicker(
      WidgetRef ref, OrderSummaryNotifier notifier) async {
    final result = await Navigator.of(context).push<Location>(
      MaterialPageRoute(
        builder: (_) => _LocationPickerScreen(
          initialLocation: ref.read(orderSummaryProvider).value?.deliveryLocation,
        ),
      ),
    );
    if (result != null) {
      notifier.onSelectedDeliveryLocation(result);
    }
  }

  void _openVoucherDialog(
    BuildContext context,
    WidgetRef ref,
    OrderSummaryNotifier notifier,
  ) async {
    await showDialogVoucherWidget<Voucher>(
      context: context,
      onValueSelected: (v) {
        notifier.onSelectedVoucher(v);
      },
    );
  }
}

// ── Location Picker Screen ───────────────────────────────────────────────────

class _LocationPickerScreen extends StatefulWidget {
  const _LocationPickerScreen({this.initialLocation});

  final Location? initialLocation;

  @override
  State<_LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<_LocationPickerScreen> {
  LatLng _pickedPosition = const LatLng(
    1.3020014,
    124.9030992,
  );
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    if (widget.initialLocation != null) {
      _pickedPosition = LatLng(
        widget.initialLocation!.latitude,
        widget.initialLocation!.longitude,
      );
    }
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BaseColor.background,
      appBar: AppBar(
        backgroundColor: BaseColor.background,
        title: Text(
          'Pilih Lokasi',
          style: BaseTypography.heading,
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.close_rounded,
            color: BaseColor.muted,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _pickedPosition,
              zoom: 16,
            ),
            onMapCreated: (controller) {
              _mapController = controller;
            },
            onCameraMove: (position) {
              _pickedPosition = position.target;
            },
            minMaxZoomPreference: const MinMaxZoomPreference(5, 19),
            mapToolbarEnabled: false,
            zoomControlsEnabled: false,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            tiltGesturesEnabled: false,
            compassEnabled: false,
            rotateGesturesEnabled: false,
            trafficEnabled: false,
            buildingsEnabled: false,
          ),

          // Center pin indicator
          const Center(
            child: Icon(
              Icons.location_on_rounded,
              color: BaseColor.accent,
              size: 40,
            ),
          ),

          // Confirm button
          Positioned(
            left: BaseSize.w20,
            right: BaseSize.w20,
            bottom: BaseSize.h24 + MediaQuery.of(context).padding.bottom,
            child: GestureDetector(
              onTap: () {
                Navigator.pop(
                  context,
                  Location(
                    latitude: _pickedPosition.latitude,
                    longitude: _pickedPosition.longitude,
                    place: '${_pickedPosition.latitude.toStringAsFixed(4)}, '
                        '${_pickedPosition.longitude.toStringAsFixed(4)}',
                  ),
                );
              },
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
                decoration: BoxDecoration(
                  color: BaseColor.accent,
                  borderRadius:
                      BorderRadius.circular(BaseSize.radiusMd),
                ),
                child: Center(
                  child: Text(
                    'Konfirmasi Lokasi',
                    style: BaseTypography.button.copyWith(
                      color: BaseColor.background,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Delivery Time Pills ──────────────────────────────────────────────────────

class _DeliveryTimePills extends StatelessWidget {
  const _DeliveryTimePills({
    required this.times,
    required this.selected,
    required this.partner,
    required this.onSelected,
  });

  final List<DeliveryTime> times;
  final DeliveryTime? selected;
  final Partner? partner;
  final void Function(DeliveryTime time, String label) onSelected;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hasOperationalHours = (partner?.openHour.isNotEmpty == true &&
        partner!.closeHour.isNotEmpty);

    final openTime = hasOperationalHours
        ? _parseHour(partner!.openHour)
        : null;
    final closeTime = hasOperationalHours
        ? _parseHour(partner!.closeHour)
        : null;

    final isWithinHours = openTime != null &&
        closeTime != null &&
        !now.isBefore(openTime) &&
        now.isBefore(closeTime);

    final nowSlot = times.where((t) => t.name == DeliveryTimeName.now && t.available);
    final scheduleSlots = times.where((t) => t.name != DeliveryTimeName.now && t.available).toList()
      ..sort((a, b) => a.start.hour.compareTo(b.start.hour));

    final pills = <Widget>[];

    // ── On-demand "Sekarang" ─────────────────────────────────────────────
    for (final slot in nowSlot) {
      if (hasOperationalHours && !isWithinHours) continue;

      final active = selected?.id == slot.id;
      final label = 'Sekarang';
      final subLabel = hasOperationalHours
          ? null
          : '${slot.start.HHmm}–${slot.end.HHmm}';

      pills.add(_buildPill(
        slot: slot,
        label: label,
        subLabel: subLabel,
        active: active,
        isNow: true,
        disabled: false,
        onTap: () => onSelected(slot, label),
      ));
    }

    // ── Schedule Slots ───────────────────────────────────────────────────
    for (final slot in scheduleSlots) {
      final slotEnd = DateTime(now.year, now.month, now.day,
          slot.end.hour, slot.end.minute);

      final isPassed = now.isAfter(slotEnd);
      final active = selected?.id == slot.id;
      final label = slot.name.translate;
      final subLabel = '${slot.start.HHmm}–${slot.end.HHmm}';

      pills.add(_buildPill(
        slot: slot,
        label: label,
        subLabel: subLabel,
        active: active,
        isNow: false,
        disabled: isPassed,
        onTap: isPassed ? null : () => onSelected(slot, label),
      ));
    }

    if (pills.isEmpty) {
      final emptyText = hasOperationalHours
          ? 'Buka pukul ${partner!.openHour}–${partner!.closeHour}'
          : 'Tidak ada jadwal tersedia';
      return Text(
        emptyText,
        style: BaseTypography.small.toMuted,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: BaseSize.w8,
          runSpacing: BaseSize.h8,
          children: pills,
        ),
        if (hasOperationalHours)
          Padding(
            padding: EdgeInsets.only(top: BaseSize.h8),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: BaseColor.success,
                    shape: BoxShape.circle,
                  ),
                ),
                Gap.w8,
                Text(
                  'Toko buka: ${partner!.openHour}–${partner!.closeHour}',
                  style: BaseTypography.tab.toMuted,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPill({
    required DeliveryTime slot,
    required String label,
    String? subLabel,
    required bool active,
    required bool isNow,
    required bool disabled,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: BaseSize.w12,
          vertical: BaseSize.h8,
        ),
        decoration: BoxDecoration(
          color: disabled
              ? BaseColor.surface
              : active
                  ? (isNow ? BaseColor.success : BaseColor.accent)
                  : BaseColor.surface,
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          border: Border.all(
            color: disabled
                ? BaseColor.border
                : active
                    ? (isNow ? BaseColor.success : BaseColor.accent)
                    : BaseColor.border,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isNow)
                  Padding(
                    padding: EdgeInsets.only(right: BaseSize.w4),
                    child: Icon(
                      Icons.rocket_launch_rounded,
                      size: 14,
                      color: active
                          ? BaseColor.white
                          : BaseColor.success,
                    ),
                  ),
                Text(
                  label,
                  style: (disabled
                          ? BaseTypography.small.toMuted
                          : active
                              ? BaseTypography.small.w600.copyWith(
                                  color: BaseColor.white,
                                )
                              : BaseTypography.small)
                      .copyWith(
                    decoration:
                        disabled ? TextDecoration.lineThrough : null,
                  ),
                ),
              ],
            ),
            if (subLabel != null)
              Text(
                subLabel,
                style: BaseTypography.tab.copyWith(
                  color: disabled
                      ? BaseColor.muted
                      : active
                          ? BaseColor.white.withAlpha(200)
                          : BaseColor.muted,
                  decoration:
                      disabled ? TextDecoration.lineThrough : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  DateTime _parseHour(String hour) {
    final parts = hour.split(':');
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
      int.tryParse(parts.first) ?? 0,
      int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
  }
}

// ── Payment Method Selector ──────────────────────────────────────────────────

class _PaymentMethodSelector extends StatelessWidget {
  const _PaymentMethodSelector({
    required this.selected,
    required this.onSelected,
  });

  final PaymentMethod? selected;
  final void Function(PaymentMethod method, String label) onSelected;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      child: Column(
        children: [
          _PaymentOption(
            icon: Icons.payments_outlined,
            label: 'Bayar di tempat (Cash)',
            active: selected == PaymentMethod.cash,
            onTap: () => onSelected(PaymentMethod.cash, 'Cash'),
            showBorder: true,
          ),
          _PaymentOption(
            icon: Icons.account_balance_outlined,
            label: 'Transfer',
            active: selected == PaymentMethod.transfer,
            onTap: () => onSelected(PaymentMethod.transfer, 'Transfer'),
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
        padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
        decoration: BoxDecoration(
          border: showBorder
              ? const Border(
                  bottom: BorderSide(color: BaseColor.border, width: 1),
                )
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: active ? BaseColor.accent : BaseColor.muted,
            ),
            Gap.w8,
            Expanded(
              child: Text(
                label,
                style: active
                    ? BaseTypography.body.toAccent
                    : BaseTypography.body,
              ),
            ),
            Icon(
              active
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: 20,
              color: active ? BaseColor.accent : BaseColor.muted,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shared Widgets ───────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(BaseSize.w12),
        decoration: BoxDecoration(
          color: BaseColor.surface,
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          border: Border.all(color: BaseColor.border),
        ),
        child: child,
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.value,
    this.muted = false,
    this.isAccent = false,
    this.isSuccess = false,
    this.isTotal = false,
  });

  final String label;
  final String value;
  final bool muted;
  final bool isAccent;
  final bool isSuccess;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: BaseSize.h8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: isTotal
                ? BaseTypography.bodyMedium.bold
                : muted
                    ? BaseTypography.small.toMuted
                    : BaseTypography.small,
          ),
          Text(
            value,
            style: (isTotal
                    ? BaseTypography.bodyMedium.bold
                    : BaseTypography.small.w500)
                .copyWith(
              color: isSuccess
                  ? BaseColor.success
                  : isAccent
                      ? BaseColor.accent
                      : muted
                          ? BaseColor.muted
                          : BaseColor.foreground,
            ),
          ),
        ],
      ),
    );
  }
}
