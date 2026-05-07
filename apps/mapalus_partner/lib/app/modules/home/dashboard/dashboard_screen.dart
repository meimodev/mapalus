import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/dashboard_controller.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/dashboard_state.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/widgets/widgets.dart';
import 'package:shimmer/shimmer.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDashboard = ref.watch(dashboardProvider);

    return ScreenWrapper(
      padding: EdgeInsets.symmetric(horizontal: BaseSize.w24),
      child: asyncDashboard.when(
        loading: () => const _DashboardShimmer(),
        error: (error, _) => _DashboardError(
          message: error.toString(),
          onRetry: () => ref.invalidate(dashboardProvider),
        ),
        data: (data) => _DashboardContent(data: data),
      ),
    );
  }
}

class _DashboardShimmer extends StatelessWidget {
  const _DashboardShimmer();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h24,
          Container(
            width: BaseSize.w80,
            height: BaseSize.h24,
            decoration: BoxDecoration(
              color: BaseColor.border,
              borderRadius: BorderRadius.circular(BaseSize.radiusSm),
            ),
          ),
          Gap.h16,
          const ShimmerPartnerInfoCard(),
          Gap.h16,
          Container(
            width: BaseSize.w80,
            height: BaseSize.h12,
            decoration: BoxDecoration(
              color: BaseColor.border,
              borderRadius: BorderRadius.circular(BaseSize.radiusSm),
            ),
          ),
          Gap.h8,
          Row(
            children: [
              const Expanded(child: ShimmerStatusCard()),
              Gap.w12,
              const Expanded(child: ShimmerStatusCard()),
              Gap.w12,
              const Expanded(child: ShimmerStatusCard()),
            ],
          ),
          Gap.h16,
          const ShimmerRevenueCard(),
          Gap.h16,
          Row(
            children: [
              const Expanded(child: _ShimmerQuickActionCard()),
              Gap.w12,
              const Expanded(child: _ShimmerQuickActionCard()),
            ],
          ),
          Gap.h24,
        ],
      ),
    );
  }
}

class _ShimmerQuickActionCard extends StatelessWidget {
  const _ShimmerQuickActionCard();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: BaseColor.surface,
      highlightColor: BaseColor.border,
      child: Container(
        padding: EdgeInsets.all(BaseSize.w12),
        decoration: BoxDecoration(
          color: BaseColor.surface,
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          border: Border.all(color: BaseColor.border),
        ),
        child: Row(
          children: [
            Container(
              width: BaseSize.w24 + BaseSize.w12,
              height: BaseSize.w24 + BaseSize.w12,
              decoration: BoxDecoration(
                color: BaseColor.border,
                borderRadius: BorderRadius.circular(BaseSize.radiusSm),
              ),
            ),
            Gap.w8,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: BaseSize.w48,
                    height: BaseSize.h12,
                    decoration: BoxDecoration(
                      color: BaseColor.border,
                      borderRadius: BorderRadius.circular(BaseSize.radiusSm),
                    ),
                  ),
                  Gap.h4,
                  Container(
                    width: BaseSize.w80,
                    height: BaseSize.h8,
                    decoration: BoxDecoration(
                      color: BaseColor.border,
                      borderRadius: BorderRadius.circular(BaseSize.radiusSm),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: BaseColor.danger,
            size: 48,
          ),
          Gap.h16,
          Text(
            message,
            style: BaseTypography.bodyMedium,
            textAlign: TextAlign.center,
          ),
          Gap.h16,
          GestureDetector(
            onTap: onRetry,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: BaseSize.w24,
                vertical: BaseSize.h12,
              ),
              decoration: BoxDecoration(
                color: BaseColor.accent,
                borderRadius: BorderRadius.circular(BaseSize.radiusMd),
              ),
              child: Text(
                'Coba Lagi',
                style: BaseTypography.button.copyWith(
                  color: BaseColor.background,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardContent extends ConsumerWidget {
  const _DashboardContent({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partner = data.partner;
    final hasOperationalHours =
        partner != null &&
        partner.openHour.isNotEmpty &&
        partner.closeHour.isNotEmpty;

    final currencyFormat = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h24,
          Text('Dashboard', style: BaseTypography.display.toAccent),
          Gap.h16,

          CardPartnerInfoWidget(
            name: partner?.name ?? 'Partner Anda',
            location: partner?.location?.place ?? 'Lokasi tidak tersedia',
            imageUrl: partner?.image ?? '',
            onPressed: () async {
              await context.pushNamed('settings');
              ref.invalidate(dashboardProvider);
            },
          ),
          Gap.h16,

          Text('Status Hari Ini', style: BaseTypography.label),
          Gap.h8,
          Row(
            children: [
              Expanded(
                child: CardPartnerStatusWidget(
                  title: 'Pesanan',
                  value: data.totalOrders.toString(),
                  color: BaseColor.accent,
                ),
              ),
              Gap.w12,
              Expanded(
                child: CardPartnerStatusWidget(
                  title: 'Selesai',
                  value: data.completedOrders.toString(),
                  color: BaseColor.success,
                ),
              ),
              Gap.w12,
              Expanded(
                child: CardPartnerStatusWidget(
                  title: 'Pending',
                  value: data.pendingOrders.toString(),
                  color: BaseColor.danger,
                ),
              ),
            ],
          ),
          Gap.h16,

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
                Text(
                  'Pendapatan Hari Ini',
                  style: BaseTypography.small.toMuted,
                ),
                Gap.h4,
                Text(
                  currencyFormat.format(data.revenue),
                  style: BaseTypography.heading.bold.toAccent,
                ),
              ],
            ),
          ),
          Gap.h16,

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Aksi Cepat', style: BaseTypography.label),
              if (hasOperationalHours)
                Text(
                  '${partner.openHour}–${partner.closeHour}',
                  style: BaseTypography.tab.toSuccess,
                ),
            ],
          ),
          Gap.h8,
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _openHoursEditor(context, ref, partner),
                  child: _QuickActionCard(
                    icon: Icons.schedule_rounded,
                    label: 'Jam Buka',
                    sublabel: hasOperationalHours
                        ? '${partner.openHour}–${partner.closeHour}'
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
    );
  }

  void _openHoursEditor(BuildContext context, WidgetRef ref, Partner? partner) {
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
        openHour: partner?.openHour ?? '',
        closeHour: partner?.closeHour ?? '',
        onSave: (open, close) async {
          final p = partner;
          if (p == null) return;
          final repo = ref.read(partnerRepoProvider);
          final updated = p.copyWith(openHour: open, closeHour: close);
          await repo.updatePartner(UpdatePartnerRequest(partner: updated));
          if (context.mounted) {
            Navigator.pop(context);
          }
        },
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
    _openTime =
        _parseTime(widget.openHour) ?? const TimeOfDay(hour: 8, minute: 0);
    _closeTime =
        _parseTime(widget.closeHour) ?? const TimeOfDay(hour: 22, minute: 0);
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
          timePickerTheme: const TimePickerThemeData(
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
          timePickerTheme: const TimePickerThemeData(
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
          Text('Atur Jam Operasional', style: BaseTypography.heading),
          Gap.h4,
          Text(
            'Jam operasional digunakan untuk menentukan kapan toko Anda menerima pesanan.',
            style: BaseTypography.small.toMuted,
          ),
          Gap.h20,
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
          GestureDetector(
            onTap: () =>
                widget.onSave(_formatTime(_openTime), _formatTime(_closeTime)),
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
