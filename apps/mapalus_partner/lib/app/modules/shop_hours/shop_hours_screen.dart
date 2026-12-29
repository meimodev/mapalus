import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/dashboard_controller.dart';

/// Redraws what depends on the time, so a shop left on screen opens and closes by itself.
final minuteProvider = StreamProvider.autoDispose<DateTime>(
  (_) => Stream.periodic(const Duration(minutes: 1), (_) => DateTime.now()),
);

/// "Buka" or "Tutup", and when that changes if it does: "Sampai 21:00".
({String status, String? change}) doorSign(Partner shop, DateTime now) {
  if (!shop.isActive) return (status: 'Nonaktif', change: 'Hubungi admin');
  // Under "Buka", "tutup 21:00" reads as closed.
  final parts = shop
      .openStatus(now)
      .replaceFirst('· tutup', '· sampai')
      .split(' · ');
  final change = parts.elementAtOrNull(1);
  return (
    status: parts.first,
    change: change == null
        ? null
        : '${change[0].toUpperCase()}${change.substring(1)}',
  );
}

/// The shop's hours, and closing or opening it now whatever they say (ADR-0016).
class ShopHoursScreen extends ConsumerWidget {
  const ShopHoursScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dashboardProvider);
    return Scaffold(
      backgroundColor: context.colors.canvas,
      appBar: const MAppBar(title: 'Jam operasional'),
      body: switch (data) {
        AsyncValue(value: final data?) when data.partner != null =>
          SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              BaseSize.w20,
              BaseSize.h8,
              BaseSize.w20,
              BaseSize.h32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DoorSign(data.partner!),
                Gap.h32,
                Text('Jadwal mingguan', style: context.text.h3),
                Gap.h4,
                Text(
                  'Berulang setiap minggu. Ketuk hari yang libur atau jamnya berbeda.',
                  style: context.text.small,
                ),
                Gap.h12,
                _Week(data.partner!),
              ],
            ),
          ),
        AsyncValue(:final error?) => Center(
          child: MEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Gagal memuat data',
            subtitle: AppException.messageOf(error),
            actionLabel: 'Coba lagi',
            onAction: () => ref.invalidate(dashboardProvider),
          ),
        ),
        _ => const Center(child: MLoading()),
      },
    );
  }
}

/// The sign on the shop's door, lit while it is open, with the slider that turns it.
class _DoorSign extends ConsumerWidget {
  const _DoorSign(this.shop);

  final Partner shop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(minuteProvider);
    final now = DateTime.now();
    final isOpen = shop.isOpenAt(now);
    final byHours = shop.copyWith(openOverride: null).isOpenAt(now);
    final (:status, :change) = doorSign(shop, now);
    return MCard(
      background: isOpen ? context.colors.brandTile : null,
      borderColor: isOpen ? context.colors.brand : null,
      padding: EdgeInsets.all(BaseSize.w20),
      child: OnBrandTile(
        active: isOpen,
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              status,
              style: context.text.displayLg.copyWith(
                color: isOpen ? context.colors.brand : null,
              ),
            ),
            if (change != null) Text(change, style: context.text.bodyLg),
            if (shop.isActive) ...[
              Gap.h16,
              MSwipeToConfirm(
                label: isOpen
                    ? 'Geser untuk tutup toko'
                    : 'Geser untuk buka toko',
                confirmedLabel: 'Menyimpan…',
                onConfirmed: () => tryOrTell(
                  context,
                  () => ref.read(partnerRepoProvider).setOpen(!isOpen),
                ),
              ),
              Gap.h12,
              Text(
                isOpen
                    ? '${shop.hasHours ? 'Setelah ditutup, pelanggan hanya bisa memesan untuk diantar saat toko buka lagi.' : 'Setelah ditutup, pelanggan tidak bisa memesan sampai kamu buka lagi.'} '
                          'Pesanan yang sudah masuk tetap berjalan.'
                    : byHours
                    ? 'Setelah dibuka, pelanggan langsung bisa memesan.'
                    : 'Setelah dibuka, pelanggan langsung bisa memesan, sampai kamu tutup atau jadwal berlaku lagi.',
                style: context.text.small,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The usual hours and the next seven days, each day drawn on a line of 24 hours. A tap changes one of them.
class _Week extends ConsumerWidget {
  const _Week(this.shop);

  final Partner shop;

  /// For [weekday], or the usual hours without one.
  Future<void> _edit(BuildContext context, WidgetRef ref, int? weekday) async {
    final changed = await showMSheet<Partner>(
      context: context,
      builder: (_) => _HoursSheet(shop: shop, weekday: weekday),
    );
    if (changed == null || !context.mounted) return;
    final saved = await tryOrTell(
      context,
      () => ref.read(partnerRepoProvider).setHours(changed),
    );
    if (!saved || !context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Jam operasional disimpan.')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(minuteProvider);
    final now = manadoTime(DateTime.now());
    final usual = shop.copyWith(dayHours: const {});
    return MCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(BaseSize.radiusLg),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Row(
              name: 'Jam biasa',
              note: 'kecuali diatur lain',
              hours: usual.hasHours ? usual.hoursOn(1) : 'Belum diatur',
              onTap: () => _edit(context, ref, null),
            ),
            Divider(height: 1, color: context.colors.border),
            Gap.h4,
            // From today, so every date is the next one its hours are for.
            for (final (i, day) in List.generate(
              7,
              (i) => now.add(Duration(days: i)),
            ).indexed)
              _Row(
                name: weekdayNames[day.weekday - 1],
                note:
                    '${DateFormat('d MMM', 'id').format(day)}'
                    '${i == 0 ? ' · hari ini' : ''}',
                hours: shop.hoursOn(day.weekday),
                line: _DayLine(
                  open: shop.openPartsOn(day.weekday),
                  now: i == 0 ? now.hour + now.minute / 60 : null,
                ),
                onTap: () => _edit(context, ref, day.weekday),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                BaseSize.w16,
                BaseSize.h4,
                BaseSize.w16,
                BaseSize.h12,
              ),
              child: ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final hour in ['00', '06', '12', '18', '24'])
                      Text(hour, style: context.text.small.tabular),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.name,
    this.note,
    required this.hours,
    this.line,
    required this.onTap,
  });

  final String name;
  final String? note;
  final String hours;
  final Widget? line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: BaseSize.w16,
          vertical: BaseSize.h12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: BaseSize.w8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(name, style: context.text.bodyStrong),
                      if (note != null) Text(note!, style: context.text.small),
                    ],
                  ),
                ),
                Gap.w8,
                Text(hours, style: context.text.body.tabular),
                Gap.w4,
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: context.colors.inkLo,
                ),
              ],
            ),
            if (line != null) ...[Gap.h8, line!],
          ],
        ),
      ),
    ),
  );
}

/// One day from 00 to 24, amber where the shop is open, with a mark at [now].
class _DayLine extends StatelessWidget {
  const _DayLine({required this.open, this.now});

  final List<({double from, double to})> open;
  final double? now;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 14,
    child: LayoutBuilder(
      builder: (context, box) {
        Widget part(double from, double to, Color color) => Positioned(
          left: box.maxWidth * from / 24,
          width: box.maxWidth * (to - from) / 24,
          top: 3,
          height: 8,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
        return Stack(
          children: [
            part(0, 24, context.colors.surfaceHi),
            for (final (:from, :to) in open)
              part(from, to, context.colors.brand),
            if (now case final now?)
              Positioned(
                left: (box.maxWidth - 3) * now / 24,
                width: 3,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.colors.inkHi,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

/// The usual hours, or one day of the week: open or not, and its own hours. Returns the shop as it then is.
class _HoursSheet extends StatefulWidget {
  const _HoursSheet({required this.shop, required this.weekday});

  final Partner shop;
  final int? weekday;

  @override
  State<_HoursSheet> createState() => _HoursSheetState();
}

class _HoursSheetState extends State<_HoursSheet> {
  Partner get _shop => widget.shop;
  int? get _weekday => widget.weekday;
  bool get _differs => _shop.dayHours.containsKey(_weekday);

  late bool _isOpen = !_differs || _shop.dayHours[_weekday] != null;
  late DayHours _hours =
      _shop.dayHours[_weekday] ??
      (
        open: _shop.openHour.isEmpty ? '08:00' : _shop.openHour,
        close: _shop.closeHour.isEmpty ? '22:00' : _shop.closeHour,
      );

  Partner get _changed => switch (_weekday) {
    null => _shop.copyWith(openHour: _hours.open, closeHour: _hours.close),
    final day => _shop.copyWith(
      dayHours: {..._shop.dayHours, day: _isOpen ? _hours : null},
    ),
  };

  @override
  Widget build(BuildContext context) {
    final name = _weekday == null ? null : weekdayNames[_weekday! - 1];
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MSheetHeader(
            title: name ?? 'Jam biasa',
            subtitle: name == null
                ? 'Untuk semua hari, kecuali yang kamu atur lain.'
                : 'Berlaku setiap hari $name.',
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              BaseSize.w20,
              0,
              BaseSize.w20,
              BaseSize.h20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (name != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Buka hari $name',
                      style: context.text.bodyStrong,
                    ),
                    value: _isOpen,
                    onChanged: (value) => setState(() => _isOpen = value),
                  ),
                if (_isOpen) ...[
                  Gap.h8,
                  Row(
                    children: [
                      Expanded(
                        child: InputWidget.timePicker(
                          label: 'Buka',
                          hint: '08:00',
                          currentInputValue: _hours.open,
                          onChanged: (value) => setState(
                            () => _hours = (open: value, close: _hours.close),
                          ),
                        ),
                      ),
                      Gap.w12,
                      Expanded(
                        child: InputWidget.timePicker(
                          label: 'Tutup',
                          hint: '22:00',
                          currentInputValue: _hours.close,
                          onChanged: (value) => setState(
                            () => _hours = (open: _hours.open, close: value),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_hours.close.compareTo(_hours.open) <= 0) ...[
                    Gap.h8,
                    Text(
                      _hours.open == _hours.close
                          ? 'Jam yang sama berarti buka 24 jam.'
                          : 'Tutup jam ${_hours.close} keesokan harinya.',
                      style: context.text.small,
                    ),
                  ],
                ],
                Gap.h20,
                MButton(
                  label: 'Simpan',
                  full: true,
                  onPressed: () => Navigator.pop(context, _changed),
                ),
                if (_differs) ...[
                  Gap.h8,
                  MButton(
                    label: 'Pakai jam biasa',
                    variant: MButtonVariant.tertiary,
                    full: true,
                    onPressed: () => Navigator.pop(
                      context,
                      _shop.copyWith(
                        dayHours: {..._shop.dayHours}..remove(_weekday),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
