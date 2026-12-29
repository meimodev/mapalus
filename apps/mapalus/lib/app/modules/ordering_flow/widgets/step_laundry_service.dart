import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Laundry flow — Step 1. Service picker per `design/screens-flows.jsx`
/// ScrLaundry: the chosen shop's laundry products (price/kg), an
/// estimated-weight field, and a "Lanjut ke penjemputan" CTA. There is no cart
/// step — the choice replaces the basket with one [ProductOrder] whose quantity
/// is the weight in kg.
class StepLaundryService extends ConsumerStatefulWidget {
  const StepLaundryService({
    super.key,
    required this.partner,
    required this.onNext,
  });

  final Partner? partner;
  final VoidCallback onNext;

  @override
  ConsumerState<StepLaundryService> createState() => _StepLaundryServiceState();
}

class _StepLaundryServiceState extends ConsumerState<StepLaundryService> {
  int _selected = 0;
  final _weightController = TextEditingController();

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _continue(Product service) async {
    final weight =
        double.tryParse(_weightController.text.trim().replaceAll(',', '.')) ??
        0;
    if (weight <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan estimasi berat dulu (kg).')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    if (!await confirmNewBasket(context, ref, service) || !mounted) return;
    ref
        .read(cartProvider.notifier)
        .replaceWith(
          ProductOrder(
            product: service,
            quantity: weight,
            totalPrice: lineTotal(weight, service.price),
          ),
        );
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    // Loaded, with its errors shown, by the merchant step before this one.
    final services = [
      for (final product
          in ref.watch(foodProvider).value?.products ?? <Product>[])
        if (product.type == ProductType.laundry &&
            product.partnerId == widget.partner?.id)
          product,
    ];
    if (services.isEmpty) {
      return Column(
        children: [
          MAppBar(title: widget.partner?.name ?? 'Laundry'),
          const Expanded(
            child: Center(
              child: MEmptyState(
                icon: Icons.dry_cleaning_rounded,
                title: 'Belum ada layanan',
                subtitle: 'Pilih tempat laundry lain.',
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MAppBar(title: widget.partner?.name ?? 'Laundry'),
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 16.h),
            children: [
              Text(
                'Pilih layanan',
                style: context.text.displayMd.copyWith(
                  color: context.colors.inkHi,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                'Estimasi berat dihitung saat penjemputan.',
                style: context.text.small.copyWith(color: context.colors.inkLo),
              ),
              SizedBox(height: 20.h),
              for (final (i, service) in services.indexed)
                Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: _ServiceCard(
                    service: service,
                    active: i == _selected,
                    onTap: () => setState(() => _selected = i),
                  ),
                ),
              SizedBox(height: 8.h),
              MField(
                label: 'Estimasi berat',
                placeholder: 'Contoh: 4',
                controller: _weightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                trailing: Text(
                  'kg',
                  style: context.text.small.copyWith(
                    color: context.colors.inkLo,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 16.h),
          child: MButton(
            label: 'Lanjut ke penjemputan',
            full: true,
            size: MButtonSize.lg,
            onPressed: () => _continue(services[_selected]),
          ),
        ),
      ],
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    required this.active,
    required this.onTap,
  });

  final Product service;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MCard(
      onTap: onTap,
      background: active ? context.colors.brandTile : null,
      borderColor: active ? context.colors.brand : null,
      child: OnBrandTile(
        active: active,
        builder: (context) => Row(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: active
                    ? context.colors.brand
                    : context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(
                Icons.dry_cleaning_rounded,
                size: 18,
                color: active ? context.colors.onBrand : context.colors.inkHi,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.name,
                    style: context.text.bodyStrong.copyWith(
                      color: context.colors.inkHi,
                    ),
                  ),
                  if (service.description.isNotEmpty) ...[
                    SizedBox(height: 2.h),
                    Text(
                      service.description,
                      style: context.text.small.copyWith(
                        color: context.colors.inkLo,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              '${service.price.formatNumberToCurrency()}/kg',
              style: context.text.bodyStrong.tabular.copyWith(
                color: context.colors.inkHi,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
