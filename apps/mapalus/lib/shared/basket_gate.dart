import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Tells the customer when the shop of [product] is closed. It still takes orders for a later slot, but
/// without one in which it is open, nothing goes into the basket. The database checks the order too.
/// Asks before [product] pushes other products out of the basket: a basket holds one shop's
/// products (ADR-0002), and laundry is always a basket of its own. Returns `true` if the caller
/// may go on, at once when nothing would be lost.
Future<bool> confirmNewBasket(
  BuildContext context,
  WidgetRef ref,
  Product product,
) async {
  final shops = ref.read(foodProvider).value?.partners ?? const <Partner>[];
  final seller = shops.where((s) => s.id == product.partnerId).firstOrNull;
  final now = DateTime.now();
  final basket = ref.read(cartProvider).productOrders;
  if (seller != null &&
      !seller.isOpenAt(now) &&
      // Once per basket.
      !basket.any((order) => order.product.partnerId == seller.id)) {
    var later = false;
    final asked = await tryOrTell(context, () async {
      final slots = await ref.read(appRepoProvider).getDeliveryTimes();
      later = slots.any((slot) => seller.takesOrderFor(slot, now));
    });
    if (!asked || !context.mounted) return false;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${seller.name}: ${seller.openStatus(now)}. '
            '${later ? 'Pesananmu diantar nanti, pilih waktunya saat bayar.' : 'Belum bisa menerima pesanan.'}',
          ),
        ),
      );
    if (!later) return false;
  }

  final lost = basket.where(
    (order) =>
        order.product.partnerId != product.partnerId ||
        product.type == ProductType.laundry &&
            order.product.type != ProductType.laundry,
  );
  if (lost.isEmpty) return true;

  final shop = shops
      .where((shop) => shop.id == lost.first.product.partnerId)
      .firstOrNull;
  final reason = product.type == ProductType.laundry
      ? 'Laundry dipesan terpisah'
      : 'Satu pesanan hanya bisa dari satu toko';

  final confirmed = await showMSheet<bool>(
    context: context,
    builder: (sheetContext) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const MSheetHeader(title: 'Ganti isi keranjang?'),
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 20.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Keranjangmu berisi pesanan dari ${shop?.name ?? 'toko lain'}. '
                '$reason, jadi isi yang lama akan dihapus.',
                style: sheetContext.text.body.copyWith(
                  color: sheetContext.colors.inkLo,
                ),
              ),
              SizedBox(height: 24.h),
              MButton(
                label: 'Ganti keranjang',
                size: MButtonSize.lg,
                full: true,
                onPressed: () => Navigator.of(sheetContext).pop(true),
              ),
              SizedBox(height: 8.h),
              MButton(
                label: 'Batal',
                variant: MButtonVariant.tertiary,
                size: MButtonSize.lg,
                full: true,
                onPressed: () => Navigator.of(sheetContext).pop(false),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  return confirmed == true && context.mounted;
}
