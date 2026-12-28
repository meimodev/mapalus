import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_report.dart';

OrderApp order(int number, OrderStatus status, {int products = 2}) {
  final at = DateTime(2026, 12, 28, 8, 57);
  return OrderApp(
    id: '$number',
    number: number,
    products: [
      for (var i = 0; i < products; i++)
        ProductOrder(
          product: Product(
            id: '$i',
            name: i.isEven
                ? 'Paket Nasi Kuning Komplit dengan Cakalang, Telur dan Sambal'
                : 'Rica Segar 🌶',
            price: 20000,
          ),
          quantity: i.isEven ? 3 : 0.5,
          totalPrice: i.isEven ? 60000 : 10000,
        ),
    ],
    partnerId: 'warung',
    status: status,
    lastUpdate: at,
    createdAt: at,
    confirmedAt: at,
    commissionRate: 0.15,
    note: 'Tolong sambalnya dipisah, satu porsi tanpa kemangi. ' * 40,
    cancelReason: status == OrderStatus.rejected ? 'Stok habis' : '',
    driverName: 'Kiki Rumondor',
    orderBy: const UserApp(id: 'budi', name: 'Budi Santoso', phone: ''),
    payment: Payment(
      id: 'p',
      orderId: '$number',
      lastUpdate: at,
      createdAt: at,
      method: PaymentMethod.cash,
      amount: 0,
      status: PaymentStatus.placed,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final days = DateTimeRange(
    start: DateTime(2026, 12),
    end: DateTime(2026, 12, 28),
  );

  test('the last day is exported whole', () {
    final moments = ReportOptions(shop: 'A', days: days).moments;
    expect(moments.start, DateTime(2026, 12));
    expect(moments.end.isAfter(DateTime(2026, 12, 28, 23, 59, 59)), isTrue);
    expect(moments.end.isBefore(DateTime(2026, 12, 29)), isTrue);
  });

  test('a shop name cannot break the file name', () {
    expect(
      ReportOptions(shop: '../Toko/Ani: 1', days: days).fileName,
      'Pesanan TokoAni 1 2026-12-01 sd 2026-12-28.pdf',
    );
  });

  test('income: what was paid, not what was refused or is under way', () {
    bool counts(OrderStatus status) => order(1, status).countsAsIncome;
    expect(OrderStatus.values.where(counts), [
      OrderStatus.delivered,
      OrderStatus.finished,
    ]);
    final unpaid = order(
      1,
      OrderStatus.canceled,
    ).copyWith(pickedUpAt: DateTime(2026));
    expect(unpaid.countsAsIncome, isTrue);
  });

  for (final detailed in [true, false]) {
    test(
      'many orders fit, also a very long one, detailed: $detailed',
      () async {
        final watch = Stopwatch()..start();
        final file = await ordersReport(
          [
            for (var i = 0; i < 300; i++)
              order(100000 + i, OrderStatus.values[i % 8]),
            order(999999, OrderStatus.finished, products: 120),
          ],
          ReportOptions(shop: 'Toko Ramai', days: days, detailed: detailed),
          await loadReportFonts(),
          madeAt: DateTime(2026, 12, 28, 14),
        );
        expect(String.fromCharCodes(file.take(4)), '%PDF');
        if (Platform.environment['REPORT_DIR'] case final dir?) {
          File('$dir/report-$detailed.pdf').writeAsBytesSync(file);
          debugPrint(
            '$detailed ${watch.elapsedMilliseconds} ms ${file.length}',
          );
        }
      },
    );
  }
}
