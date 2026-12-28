import 'dart:isolate';

import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

enum ReportFilter {
  all('Semua status', OrderStatus.values),
  done('Sampai & selesai', [OrderStatus.delivered, OrderStatus.finished]),
  running('Berjalan', [
    OrderStatus.placed,
    OrderStatus.accepted,
    OrderStatus.claimed,
    OrderStatus.inTransit,
  ]),
  dropped('Ditolak & batal', [OrderStatus.rejected, OrderStatus.canceled]);

  const ReportFilter(this.label, this.statuses);

  final String label;
  final List<OrderStatus> statuses;
}

/// What the shop chose to export.
class ReportOptions {
  const ReportOptions({
    required this.shop,
    required this.days,
    this.filter = ReportFilter.all,
    this.detailed = true,
    this.withCustomer = true,
  });

  final String shop;

  /// The first and the last day, both included.
  final DateTimeRange days;
  final ReportFilter filter;

  /// Every product, step and amount of an order, or one line for each order.
  final bool detailed;

  /// The customer's name and note. Without them the file is safer to pass on.
  final bool withCustomer;

  /// From the start of the first day to the end of the last one.
  DateTimeRange get moments => DateTimeRange(
    start: DateTime(days.start.year, days.start.month, days.start.day),
    end: DateTime(
      days.end.year,
      days.end.month,
      days.end.day + 1,
    ).subtract(const Duration(microseconds: 1)),
  );

  String get period {
    final day = DateFormat('d MMMM yyyy', 'id');
    final (first, last) = (day.format(days.start), day.format(days.end));
    return first == last ? first : '$first – $last';
  }

  String get fileName {
    final day = DateFormat('yyyy-MM-dd');
    final name = shop.replaceAll(RegExp(r'[^\w ]'), '').trim();
    return 'Pesanan $name ${day.format(days.start)} sd '
        '${day.format(days.end)}.pdf';
  }
}

typedef ReportFonts = ({ByteData regular, ByteData bold});

Future<ReportFonts> loadReportFonts() async {
  const folder = 'packages/mapalus_flutter_commons/assets/fonts';
  return (
    regular: await rootBundle.load('$folder/Figtree-Regular.ttf'),
    bold: await rootBundle.load('$folder/Figtree-SemiBold.ttf'),
  );
}

final _ink = PdfColor.fromHex('1C1B19');
final _quiet = PdfColor.fromHex('66615A');
final _line = PdfColor.fromHex('E5E0D8');

/// [ordersReport] without holding up the screen, as many orders take seconds on a phone.
Future<Uint8List> ordersReportInBackground(
  List<OrderApp> orders,
  ReportOptions options,
) async {
  final fonts = await loadReportFonts();
  final now = DateTime.now();
  return Isolate.run(() => ordersReport(orders, options, fonts, madeAt: now));
}

/// An A4 report of [orders], which are newest first, as the repo gives them.
Future<Uint8List> ordersReport(
  List<OrderApp> orders,
  ReportOptions options,
  ReportFonts fonts, {
  required DateTime madeAt,
}) async {
  await initializeDateFormatting('id'); // it may run in its own isolate
  final shown = orders.reversed.toList();
  final small = pw.TextStyle(fontSize: 9, color: _quiet);
  final document = pw.Document(title: options.fileName);
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      maxPages: 5000, // the package stops at 20
      theme: pw.ThemeData.withFont(
        base: pw.Font.ttf(fonts.regular),
        bold: pw.Font.ttf(fonts.bold),
      ).copyWith(defaultTextStyle: pw.TextStyle(fontSize: 10, color: _ink)),
      footer: (page) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 12),
        child: _pair(
          'Dibuat ${DateFormat('d MMMM yyyy, HH.mm', 'id').format(madeAt)}',
          'Halaman ${page.pageNumber} dari ${page.pagesCount}',
          style: small,
        ),
      ),
      build: (_) => [
        pw.Text('Laporan pesanan', style: _bold(20)),
        pw.SizedBox(height: 4),
        pw.Text(_plain(options.shop), style: _bold(12)),
        pw.Text('${options.period} · ${options.filter.label}'),
        pw.SizedBox(height: 16),
        ..._totals(shown, small),
        pw.SizedBox(height: 20),
        if (options.detailed)
          for (final order in shown) _details(order, options, small)
        else
          _table(shown, options),
      ],
    ),
  );
  return document.save();
}

List<pw.Widget> _totals(List<OrderApp> orders, pw.TextStyle small) {
  final earned = orders.where((o) => o.countsAsIncome);
  double sum(double Function(OrderApp) amount) =>
      earned.fold(0, (total, o) => total + amount(o));
  int count(ReportFilter filter) =>
      orders.where((o) => filter.statuses.contains(o.status)).length;

  return [
    _pair('Jumlah pesanan', '${orders.length}'),
    _pair(
      'Sampai & selesai ${count(ReportFilter.done)} · '
          'Berjalan ${count(ReportFilter.running)} · '
          'Ditolak & batal ${count(ReportFilter.dropped)}',
      '',
      style: small,
    ),
    pw.Divider(color: _line, height: 16),
    _pair('Subtotal pesanan yang dihitung', _rp(sum((o) => o.foodPrice))),
    _pair('Komisi Mapalus', _rp(-sum((o) => o.commission))),
    pw.SizedBox(height: 4),
    _pair('Pendapatan toko', _rp(sum((o) => o.shopIncome)), style: _bold(13)),
    pw.SizedBox(height: 4),
    pw.Text(
      'Dihitung dari pesanan yang sampai atau selesai, dan yang batal setelah '
      'diambil kurir.',
      style: small,
    ),
  ];
}

pw.Widget _details(OrderApp order, ReportOptions options, pw.TextStyle small) {
  final day = DateFormat('d MMM yyyy', 'id');
  final time = DateFormat('d MMM HH.mm', 'id');
  final steps = [
    ('Masuk', order.createdAt),
    ('Diterima', order.confirmedAt),
    ('Diambil kurir', order.pickedUpAt),
    ('Sampai', order.deliveredAt),
  ];
  final block = pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Divider(color: _line, height: 20),
      _pair(
        '#${order.number}'
        '${options.withCustomer ? ' · ${_plain(order.orderBy.name)}' : ''}',
        _status(order),
        style: _bold(11),
      ),
      pw.Text(
        [
          for (final (step, at) in steps)
            if (at != null) '$step ${time.format(at.toLocal())}',
        ].join(' · '),
        style: small,
      ),
      if (order.delivery case final delivery?)
        pw.Text(
          delivery.selectedTime.isNow
              ? 'Antar sekarang'
              : 'Antar ${day.format(delivery.selectedDate.toLocal())}, '
                    '${delivery.selectedTime.name.translate} '
                    '${delivery.selectedTime.window}',
          style: small,
        ),
      if (order.driverName.isNotEmpty)
        pw.Text('Kurir ${_plain(order.driverName)}', style: small, maxLines: 1),
      pw.SizedBox(height: 6),
      for (final item in order.products)
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(
              width: 34,
              child: pw.Text(
                '${item.quantity.toStringWithoutPointZeroTrail()}×',
              ),
            ),
            pw.Expanded(child: pw.Text(_plain(item.product.name), maxLines: 3)),
            pw.SizedBox(
              width: 80,
              child: pw.Text(
                '@ ${_rp(item.product.price)}',
                style: small,
                textAlign: pw.TextAlign.right,
              ),
            ),
            pw.SizedBox(
              width: 90,
              child: pw.Text(
                _rp(item.totalPrice),
                textAlign: pw.TextAlign.right,
              ),
            ),
          ],
        ),
      if (options.withCustomer && order.note.isNotEmpty)
        pw.Text('Catatan: ${_plain(order.note)}', style: small, maxLines: 8),
      if (order.cancelReason.isNotEmpty)
        pw.Text(
          'Alasan: ${_plain(order.cancelReason)}',
          style: small,
          maxLines: 4,
        ),
      pw.SizedBox(height: 6),
      if (order.countsAsIncome) ...[
        _pair(
          'Komisi Mapalus (${formatPercent(order.commissionRate)}%)',
          _rp(-order.commission),
          style: small,
        ),
        _pair('Pendapatan toko', _rp(order.shopIncome), style: _bold(10)),
      ],
    ],
  );
  // One order stays on one page, unless it could be longer than a page.
  return order.products.length > 10 ? block : pw.Inseparable(child: block);
}

pw.Widget _table(List<OrderApp> orders, ReportOptions options) {
  final time = DateFormat('d MMM yyyy HH.mm', 'id');
  const right = pw.Alignment.centerRight;
  final amounts = options.withCustomer ? 4 : 3;
  return pw.TableHelper.fromTextArray(
    border: pw.TableBorder(horizontalInside: pw.BorderSide(color: _line)),
    headerStyle: _bold(9),
    headerAlignment: pw.Alignment.centerLeft,
    cellStyle: const pw.TextStyle(fontSize: 9),
    cellPadding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 3),
    cellAlignments: {for (var i = 0; i < 3; i++) amounts + i: right},
    headerAlignments: {for (var i = 0; i < 3; i++) amounts + i: right},
    columnWidths: {if (options.withCustomer) 2: const pw.FlexColumnWidth()},
    headers: [
      'Nomor',
      'Masuk',
      if (options.withCustomer) 'Pelanggan',
      'Status',
      'Subtotal',
      'Komisi',
      'Pendapatan',
    ],
    data: [
      for (final order in orders)
        [
          '#${order.number}',
          time.format(order.createdAt.toLocal()),
          if (options.withCustomer) _plain(order.orderBy.name),
          _status(order),
          _rp(order.foodPrice),
          order.countsAsIncome ? _rp(-order.commission) : '-',
          order.countsAsIncome ? _rp(order.shopIncome) : '-',
        ],
    ],
  );
}

/// As on the orders screen, where a delivered order is under "Sampai".
String _status(OrderApp order) =>
    order.status == OrderStatus.delivered ? 'Sampai' : order.status.translate;

/// Without emoji: the font has none, and would show a box.
String _plain(String text) => text
    .replaceAll(
      RegExp(
        r'[\u{1F000}-\u{1FFFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]',
        unicode: true,
      ),
      '',
    )
    .trim();

pw.TextStyle _bold(double size) =>
    pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold, color: _ink);

pw.Widget _pair(String left, String right, {pw.TextStyle? style}) => pw.Row(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  children: [
    pw.Expanded(child: pw.Text(left, style: style, maxLines: 2)),
    pw.SizedBox(width: 12),
    pw.Text(right, style: style),
  ],
);

String _rp(double amount) {
  final digits = NumberFormat('#,###', 'id').format(amount.abs().round());
  return '${amount < 0 ? '-' : ''}Rp $digits';
}
