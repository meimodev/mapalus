import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:printing/printing.dart';

import 'orders_report.dart';

/// Where a finished report goes: the phone's own share and print screens.
class ReportOutput {
  const ReportOutput();

  Future<void> share(Uint8List file, String name) =>
      Printing.sharePdf(bytes: file, filename: name);

  /// Also saves: on Android the print screen has "Save as PDF".
  Future<void> print(Uint8List file, String name) =>
      Printing.layoutPdf(onLayout: (_) => file, name: name);
}

final reportOutputProvider = Provider((_) => const ReportOutput());

void showOrdersExportSheet(BuildContext context) =>
    showMSheet(context: context, builder: (_) => const _ExportSheet());

class _ExportSheet extends ConsumerStatefulWidget {
  const _ExportSheet();

  @override
  ConsumerState<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<_ExportSheet> {
  final _today = DateUtils.dateOnly(DateTime.now());

  late final _periods = [
    ('Hari ini', DateTimeRange(start: _today, end: _today)),
    (
      '7 hari terakhir',
      DateTimeRange(start: DateUtils.addDaysToDate(_today, -6), end: _today),
    ),
    (
      'Bulan ini',
      DateTimeRange(start: DateTime(_today.year, _today.month), end: _today),
    ),
    (
      'Bulan lalu',
      DateTimeRange(
        start: DateTime(_today.year, _today.month - 1),
        end: DateTime(_today.year, _today.month, 0),
      ),
    ),
  ];
  late var _days = _periods[2].$2;
  late String? _period = _periods[2].$1; // null: the shop's own dates
  var _filter = ReportFilter.all;
  var _detailed = true;
  var _withCustomer = true;

  bool _busy = false;
  String? _error;

  ReportOptions _options(String shop) => ReportOptions(
    shop: shop,
    days: _days,
    filter: _filter,
    detailed: _detailed,
    withCustomer: _withCustomer,
  );

  Future<void> _pickDays() async {
    final days = await showDateRangePicker(
      context: context,
      firstDate: DateTime(_today.year - 5),
      lastDate: _today,
      initialDateRange: _days,
      helpText: 'Pilih periode',
      saveText: 'Pilih',
    );
    if (days == null || !mounted) return;
    setState(() {
      _days = days;
      _period = null;
    });
  }

  Future<void> _export(
    Future<void> Function(Uint8List file, String name) send,
  ) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      final orders = await ref
          .read(orderRepoProvider)
          .readOrders(
            GetOrdersRequest(
              partnerId: ref.read(currentUserProvider)!.partnerId,
              dateRange: _options('').moments,
            ),
          );
      final chosen = [
        for (final order in orders)
          if (_filter.statuses.contains(order.status)) order,
      ];
      if (chosen.isEmpty) {
        error = 'Tidak ada pesanan untuk periode dan status ini.';
      } else {
        final options = _options(chosen.first.partnerName);
        final file = await ordersReportInBackground(chosen, options);
        if (!mounted) return; // closed meanwhile
        await send(file, options.fileName);
      }
    } catch (e) {
      error = AppException.messageOf(e);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final output = ref.watch(reportOutputProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const MSheetHeader(
          title: 'Ekspor pesanan',
          subtitle: 'Kirim, cetak, atau simpan sebagai PDF.',
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 12.h),
            // Nothing changes while the report is made.
            child: IgnorePointer(
              ignoring: _busy,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Periode', style: context.text.bodyStrong),
                  SizedBox(height: 8.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: [
                      for (final (name, days) in _periods)
                        MChip(
                          label: name,
                          active: _period == name,
                          onTap: () => setState(() {
                            _period = name;
                            _days = days;
                          }),
                        ),
                      MChip(
                        label: 'Pilih tanggal',
                        active: _period == null,
                        leading: const Icon(Icons.calendar_today_rounded),
                        onTap: _pickDays,
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    _options('').period,
                    style: context.text.body.copyWith(
                      color: context.colors.inkLo,
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Text('Status', style: context.text.bodyStrong),
                  SizedBox(height: 8.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: [
                      for (final filter in ReportFilter.values)
                        MChip(
                          label: filter.label,
                          active: _filter == filter,
                          onTap: () => setState(() => _filter = filter),
                        ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  _toggle(
                    'Rincian setiap pesanan',
                    'Produk, jumlah, waktu, dan komisi. Tanpa ini, satu baris '
                        'per pesanan.',
                    _detailed,
                    (value) => _detailed = value,
                  ),
                  _toggle(
                    'Data pelanggan',
                    'Nama dan catatan pelanggan.',
                    _withCustomer,
                    (value) => _withCustomer = value,
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 20.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error case final error?) ...[
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: context.text.small.copyWith(
                    color: context.colors.danger,
                  ),
                ),
                SizedBox(height: 12.h),
              ],
              MButton(
                label: 'Bagikan PDF',
                full: true,
                loading: _busy,
                onPressed: _busy ? null : () => _export(output.share),
              ),
              SizedBox(height: 8.h),
              MButton(
                label: 'Cetak atau simpan',
                variant: MButtonVariant.secondary,
                full: true,
                onPressed: _busy ? null : () => _export(output.print),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _toggle(
    String title,
    String subtitle,
    bool value,
    void Function(bool value) change,
  ) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title, style: context.text.bodyStrong),
    subtitle: Text(
      subtitle,
      style: context.text.small.copyWith(color: context.colors.inkLo),
    ),
    value: value,
    onChanged: (value) => setState(() => change(value)),
  );
}
