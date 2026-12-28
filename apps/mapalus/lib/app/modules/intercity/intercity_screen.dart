import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/shared/routes.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Intercity (Antar Kota) booking per `design/screens-flows.jsx`
/// ScrIntercityRoute. Dummy data — no Trip/Vehicle backend yet
/// (see `docs/REVAMP_PLAN.md` Iter 3.5).
class IntercityScreen extends StatefulWidget {
  const IntercityScreen({super.key});

  @override
  State<IntercityScreen> createState() => _IntercityScreenState();
}

class _Vehicle {
  const _Vehicle(this.name, this.detail, this.price);
  final String name;
  final String detail;
  final int price;
}

const _vehicles = <_Vehicle>[
  _Vehicle('Standar', 'Avanza · 4 penumpang', 85000),
  _Vehicle('Premium', 'Innova · AC dingin · Wi-Fi', 145000),
  _Vehicle('Hemat (sharing)', 'Patungan dgn penumpang lain', 55000),
];

class _IntercityScreenState extends State<IntercityScreen> {
  int _vehicle = 1;
  String _dateLabel = 'Sab, 9 Mei';
  String _time = '08:00';

  Future<void> _pickDate() async {
    final result = await showModalBottomSheet<({String date, String time})>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _DatePickerSheet(date: _dateLabel, time: _time),
    );
    if (result != null) {
      setState(() {
        _dateLabel = result.date;
        _time = result.time;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            const MAppBar(title: 'Antar Kota'),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 16.h),
                children: [
                  Text('Mau ke mana?', style: context.text.displayMd),
                  SizedBox(height: 6.h),
                  Text(
                    'Atur perjalanan antar kota di Sulawesi Utara.',
                    style: context.text.body.copyWith(
                      color: context.colors.inkLo,
                    ),
                  ),
                  SizedBox(height: 20.h),
                  const _RouteCard(),
                  SizedBox(height: 16.h),
                  Row(
                    children: [
                      Expanded(
                        child: _InfoCard(
                          icon: Icons.schedule_rounded,
                          label: 'Tanggal & jam',
                          value: _dateLabel,
                          sub: '$_time WITA',
                          onTap: _pickDate,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      const Expanded(
                        child: _InfoCard(
                          icon: Icons.people_alt_rounded,
                          label: 'Penumpang',
                          value: '2 orang',
                          sub: 'Tanpa bagasi besar',
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  Text('Pilih kendaraan', style: context.text.bodyStrong),
                  SizedBox(height: 10.h),
                  ...List.generate(_vehicles.length, (i) {
                    final v = _vehicles[i];
                    final active = i == _vehicle;
                    return Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: MCard(
                        onTap: () => setState(() => _vehicle = i),
                        background: active ? context.colors.brandTile : null,
                        borderColor: active ? context.colors.brand : null,
                        child: OnBrandTile(
                          active: active,
                          builder: (context) => Row(
                            children: [
                              Container(
                                width: 48.w,
                                height: 36.w,
                                decoration: context.colors.tile(
                                  radius: 8.r,
                                  fill: context.colors.surfaceAlt,
                                ),
                                child: Icon(
                                  Icons.directions_car_rounded,
                                  size: 22,
                                  color: context.colors.inkHi,
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      v.name,
                                      style: context.text.bodyStrong.copyWith(
                                        color: context.colors.inkHi,
                                      ),
                                    ),
                                    SizedBox(height: 2.h),
                                    Text(
                                      v.detail,
                                      style: context.text.small.copyWith(
                                        color: context.colors.inkLo,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Text(
                                v.price.toDouble().formatNumberToCurrency(),
                                style: context.text.bodyStrong.tabular.copyWith(
                                  color: context.colors.inkHi,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 16.h),
              child: MButton(
                label: 'Booking untuk $_dateLabel',
                full: true,
                size: MButtonSize.lg,
                onPressed: () => context.pushNamed(Routes.intercityNoDriver),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard();

  @override
  Widget build(BuildContext context) {
    Widget point({
      required Color color,
      required bool square,
      required String label,
      required String place,
    }) => Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: square ? BoxShape.rectangle : BoxShape.circle,
            borderRadius: square ? BorderRadius.circular(2) : null,
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: context.text.small.copyWith(color: context.colors.inkLo),
              ),
              Text(
                place,
                style: context.text.bodyStrong.copyWith(
                  color: context.colors.inkHi,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return MCard(
      child: Column(
        children: [
          point(
            color: context.colors.brand,
            square: false,
            label: 'Dari',
            place: 'Megamas, Manado',
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            child: Divider(height: 1, color: context.colors.border),
          ),
          point(
            color: context.colors.danger,
            square: true,
            label: 'Ke',
            place: 'Tomohon, Pasar Beriman',
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String sub;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return MCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: context.colors.brand),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: context.text.overline.copyWith(
                    color: context.colors.inkLo,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            value,
            style: context.text.bodyStrong.copyWith(
              color: context.colors.inkHi,
            ),
          ),
          Text(
            sub,
            style: context.text.small.copyWith(color: context.colors.inkLo),
          ),
        ],
      ),
    );
  }
}

class _DatePickerSheet extends StatefulWidget {
  const _DatePickerSheet({required this.date, required this.time});

  final String date;
  final String time;

  @override
  State<_DatePickerSheet> createState() => _DatePickerSheetState();
}

class _DatePickerSheetState extends State<_DatePickerSheet> {
  static const _days = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
  static const _times = ['06:00', '07:00', '08:00', '09:00', '10:00', '12:00'];

  int _selectedDay = 9;
  late String _time = widget.time;

  String get _label {
    // 9 Mei → weekday label derived from a fixed reference (dummy).
    const dow = ['Sab', 'Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum'];
    return '${dow[_selectedDay % 7]}, $_selectedDay Mei';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20.w,
        8.h,
        20.w,
        16.h + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: EdgeInsets.only(bottom: 14.h),
              decoration: BoxDecoration(
                color: context.colors.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Text('Pilih tanggal & jam', style: context.text.h3),
          SizedBox(height: 14.h),
          Text('Mei 2026', style: context.text.bodyStrong),
          SizedBox(height: 8.h),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              ..._days.map(
                (d) => Center(
                  child: Text(
                    d,
                    style: context.text.small.copyWith(
                      color: context.colors.inkLo,
                    ),
                  ),
                ),
              ),
              ...List.generate(31, (i) {
                final day = i + 1;
                final selected = day == _selectedDay;
                return GestureDetector(
                  onTap: () => setState(() => _selectedDay = day),
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? context.colors.brand : null,
                    ),
                    child: Center(
                      child: Text(
                        '$day',
                        style: context.text.small.copyWith(
                          color: selected
                              ? context.colors.onBrand
                              : context.colors.inkHi,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
          SizedBox(height: 14.h),
          Text(
            'JAM KEBERANGKATAN',
            style: context.text.overline.copyWith(color: context.colors.inkLo),
          ),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: _times
                .map(
                  (t) => MChip(
                    label: t,
                    active: t == _time,
                    onTap: () => setState(() => _time = t),
                  ),
                )
                .toList(),
          ),
          SizedBox(height: 20.h),
          MButton(
            label: 'Konfirmasi · $_label · $_time',
            full: true,
            size: MButtonSize.lg,
            onPressed: () =>
                Navigator.pop(context, (date: _label, time: _time)),
          ),
        ],
      ),
    );
  }
}
