import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/widgets/widgets.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Partner? _partner;

  @override
  void initState() {
    super.initState();
    _loadPartner();
  }

  Future<void> _loadPartner() async {
    final repo = ref.read(partnerRepoProvider);
    final current = await repo.getCurrentPartner();
    if (mounted) {
      setState(() => _partner = current);
    }
  }

  Future<void> _saveOperationalHours(String openHour, String closeHour) async {
    final repo = ref.read(partnerRepoProvider);
    final current = await repo.getCurrentPartner();
    if (current == null) return;

    final updated = current.copyWith(
      openHour: openHour,
      closeHour: closeHour,
    );
    await repo.updatePartner(
      UpdatePartnerRequest(partner: updated),
    );
    if (mounted) {
      setState(() => _partner = updated);
    }
  }

  void _openHoursEditor() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: BaseColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BaseSize.radiusMd),
        ),
      ),
      builder: (_) => _HoursEditorSheet(
        openHour: _partner?.openHour ?? '',
        closeHour: _partner?.closeHour ?? '',
        onSave: (open, close) {
          _saveOperationalHours(open, close);
          Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _openSettings() async {
    await context.pushNamed('settings');
    _loadPartner();
  }

  @override
  Widget build(BuildContext context) {
    final hasOperationalHours =
        _partner?.openHour.isNotEmpty == true &&
            _partner!.closeHour.isNotEmpty;

    return ScreenWrapper(
      padding: EdgeInsets.symmetric(horizontal: BaseSize.w24),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Gap.h24,
            Text(
              'Dashboard',
              style: BaseTypography.display.toAccent,
            ),
            Gap.h16,

            // ── Partner Info Card ─────────────────────────────────────────
            CardPartnerInfoWidget(
              name: _partner?.name ?? 'Partner Anda',
              location: _partner?.location?.place ?? 'Lokasi tidak tersedia',
              imageUrl: _partner?.image ?? '',
              onPressed: _openSettings,
            ),
            Gap.h16,

            // ── Status Grid ───────────────────────────────────────────────
            Text('Status Hari Ini', style: BaseTypography.label),
            Gap.h8,
            Row(
              children: [
                Expanded(
                  child: CardPartnerStatusWidget(
                    title: 'Pesanan',
                    value: '12',
                    color: BaseColor.accent,
                  ),
                ),
                Gap.w12,
                Expanded(
                  child: CardPartnerStatusWidget(
                    title: 'Selesai',
                    value: '9',
                    color: BaseColor.success,
                  ),
                ),
                Gap.w12,
                Expanded(
                  child: CardPartnerStatusWidget(
                    title: 'Pending',
                    value: '3',
                    color: BaseColor.danger,
                  ),
                ),
              ],
            ),
            Gap.h16,

            // ── Revenue Card ──────────────────────────────────────────────
            Container(
              padding: EdgeInsets.all(BaseSize.w16),
              decoration: BoxDecoration(
                color: BaseColor.surface,
                borderRadius: BorderRadius.circular(BaseSize.radiusMd),
                border: Border.all(color: BaseColor.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pendapatan Hari Ini',
                      style: BaseTypography.small.toMuted),
                  Gap.h4,
                  Text(
                    'Rp 1.250.000',
                    style: BaseTypography.heading.bold.toAccent,
                  ),
                  Gap.h8,
                  Row(
                    children: [
                      const Icon(Icons.trending_up_rounded,
                          size: 14, color: BaseColor.success),
                      Gap.w4,
                      Text('+12% dari kemarin',
                          style: BaseTypography.small.toSuccess),
                    ],
                  ),
                ],
              ),
            ),
            Gap.h16,

            // ── Quick Actions ─────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Aksi Cepat', style: BaseTypography.label),
                if (hasOperationalHours)
                  Text(
                    '${_partner?.openHour}–${_partner?.closeHour}',
                    style: BaseTypography.tab.toSuccess,
                  ),
              ],
            ),
            Gap.h8,
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _openHoursEditor,
                    child: _QuickActionCard(
                      icon: Icons.schedule_rounded,
                      label: 'Jam Buka',
                      sublabel: hasOperationalHours
                          ? '${_partner!.openHour}–${_partner!.closeHour}'
                          : 'Atur jam buka',
                      color: hasOperationalHours
                          ? BaseColor.success
                          : BaseColor.muted,
                    ),
                  ),
                ),
                Gap.w12,
                const Expanded(
                  child: _QuickActionCard(
                    icon: Icons.history_rounded,
                    label: 'Riwayat',
                    sublabel: 'Lihat Semua',
                    color: BaseColor.accent,
                  ),
                ),
              ],
            ),
            Gap.h24,
          ],
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String sublabel;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(BaseSize.w12),
      decoration: BoxDecoration(
        color: BaseColor.surface,
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        border: Border.all(color: BaseColor.border),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(BaseSize.w8),
            decoration: BoxDecoration(
              color: color.withAlpha(30),
              borderRadius: BorderRadius.circular(BaseSize.radiusSm),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          Gap.w8,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: BaseTypography.bodyMedium.bold),
              Text(sublabel, style: BaseTypography.small.toMuted),
            ],
          ),
        ],
      ),
    );
  }
}

class _HoursEditorSheet extends StatefulWidget {
  const _HoursEditorSheet({
    required this.openHour,
    required this.closeHour,
    required this.onSave,
  });

  final String openHour;
  final String closeHour;
  final void Function(String openHour, String closeHour) onSave;

  @override
  State<_HoursEditorSheet> createState() => _HoursEditorSheetState();
}

class _HoursEditorSheetState extends State<_HoursEditorSheet> {
  late TimeOfDay _openTime;
  late TimeOfDay _closeTime;

  @override
  void initState() {
    super.initState();
    _openTime = _parseTime(widget.openHour) ?? const TimeOfDay(hour: 8, minute: 0);
    _closeTime = _parseTime(widget.closeHour) ?? const TimeOfDay(hour: 22, minute: 0);
  }

  TimeOfDay? _parseTime(String time) {
    if (time.isEmpty) return null;
    final parts = time.split(':');
    final h = int.tryParse(parts.first);
    final m = parts.length > 1 ? int.tryParse(parts[1]) : 0;
    if (h == null) return null;
    return TimeOfDay(hour: h, minute: m ?? 0);
  }

  String _formatTime(TimeOfDay tod) {
    final h = tod.hour.toString().padLeft(2, '0');
    final m = tod.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickOpenTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _openTime,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          timePickerTheme: TimePickerThemeData(
            backgroundColor: BaseColor.surface,
            dialHandColor: BaseColor.accent,
            hourMinuteColor: BaseColor.accent,
            dayPeriodColor: BaseColor.accentSubtle,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _openTime = picked);
    }
  }

  Future<void> _pickCloseTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _closeTime,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          timePickerTheme: TimePickerThemeData(
            backgroundColor: BaseColor.surface,
            dialHandColor: BaseColor.accent,
            hourMinuteColor: BaseColor.accent,
            dayPeriodColor: BaseColor.accentSubtle,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _closeTime = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        BaseSize.w24,
        BaseSize.h16,
        BaseSize.w24,
        BaseSize.h24 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: BaseColor.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Gap.h16,
          Text(
            'Atur Jam Operasional',
            style: BaseTypography.heading,
          ),
          Gap.h4,
          Text(
            'Jam operasional digunakan untuk menentukan kapan toko Anda menerima pesanan.',
            style: BaseTypography.small.toMuted,
          ),
          Gap.h20,

          // ── Open Time ────────────────────────────────────────────────────
          GestureDetector(
            onTap: _pickOpenTime,
            child: Container(
              padding: EdgeInsets.all(BaseSize.w16),
              decoration: BoxDecoration(
                color: BaseColor.surface,
                borderRadius: BorderRadius.circular(BaseSize.radiusMd),
                border: Border.all(color: BaseColor.border),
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
                      Icons.login_rounded,
                      size: 20,
                      color: BaseColor.success,
                    ),
                  ),
                  Gap.w12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Jam Buka', style: BaseTypography.bodyMedium),
                        Gap.h4,
                        Text(
                          _openTime.format(context),
                          style: BaseTypography.body.toAccent.bold,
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
          ),

          Gap.h12,

          // ── Close Time ───────────────────────────────────────────────────
          GestureDetector(
            onTap: _pickCloseTime,
            child: Container(
              padding: EdgeInsets.all(BaseSize.w16),
              decoration: BoxDecoration(
                color: BaseColor.surface,
                borderRadius: BorderRadius.circular(BaseSize.radiusMd),
                border: Border.all(color: BaseColor.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: BaseColor.danger.withAlpha(30),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.logout_rounded,
                      size: 20,
                      color: BaseColor.danger,
                    ),
                  ),
                  Gap.w12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Jam Tutup', style: BaseTypography.bodyMedium),
                        Gap.h4,
                        Text(
                          _closeTime.format(context),
                          style: BaseTypography.body.toAccent.bold,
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
          ),

          Gap.h20,

          // ── Save Button ──────────────────────────────────────────────────
          GestureDetector(
            onTap: () => widget.onSave(
              _formatTime(_openTime),
              _formatTime(_closeTime),
            ),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
              decoration: BoxDecoration(
                color: BaseColor.accent,
                borderRadius: BorderRadius.circular(BaseSize.radiusMd),
              ),
              child: Center(
                child: Text(
                  'Simpan',
                  style: BaseTypography.button.copyWith(
                    color: BaseColor.background,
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
