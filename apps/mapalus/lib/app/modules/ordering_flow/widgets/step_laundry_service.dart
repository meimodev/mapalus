import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Laundry flow — Step 0. Service-type picker per `design/screens-flows.jsx`
/// ScrLaundry: four service cards (price/kg), an estimated-weight field, and a
/// "Lanjut ke penjemputan" CTA. There is no product cart — the picker
/// synthesises a single [ProductOrder] (service × est. weight at the per-kg
/// rate, fixed product id so re-selection replaces) and hands off to the shared
/// summary/processing steps.
class StepLaundryService extends ConsumerStatefulWidget {
  const StepLaundryService({super.key, required this.onNext});

  final VoidCallback onNext;

  @override
  ConsumerState<StepLaundryService> createState() => _StepLaundryServiceState();
}

class _LaundryService {
  const _LaundryService(this.name, this.ratePerKg, this.detail);
  final String name;
  final double ratePerKg;
  final String detail;
}

const _services = <_LaundryService>[
  _LaundryService('Cuci kering + setrika', 12000, '2 hari · paling laris'),
  _LaundryService('Cuci kering saja', 8000, '1 hari'),
  _LaundryService('Setrika saja', 6000, '1 hari'),
  _LaundryService('Express (selesai hari ini)', 20000, '6 jam'),
];

class _StepLaundryServiceState extends ConsumerState<StepLaundryService> {
  int _selected = 0;
  final _weightController = TextEditingController();

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  void _continue() {
    final service = _services[_selected];
    final weight = double.tryParse(_weightController.text.trim()) ?? 0;
    if (weight <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan estimasi berat dulu (kg).')),
      );
      return;
    }

    final product = Product(
      id: 'laundry-service',
      name: service.name,
      price: service.ratePerKg,
      category: 'Laundry',
      type: ProductType.laundry,
      weight: 1,
    );
    ref
        .read(cartProvider.notifier)
        .addOrUpdateProduct(
          ProductOrder(
            product: product,
            quantity: weight,
            totalPrice: service.ratePerKg * weight,
          ),
        );
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MAppBar(title: 'Laundry'),
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 16.h),
            children: [
              Text(
                'Pilih layanan',
                style: BaseTypography.displayMd.copyWith(
                  color: BaseColor.inkHi,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                'Estimasi berat dihitung saat penjemputan.',
                style: BaseTypography.small.copyWith(color: BaseColor.inkLo),
              ),
              SizedBox(height: 20.h),
              ...List.generate(_services.length, (i) {
                final s = _services[i];
                final active = i == _selected;
                return Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: MCard(
                    onTap: () => setState(() => _selected = i),
                    background: active ? BaseColor.brandSoft : null,
                    borderColor: active ? BaseColor.brand : null,
                    child: Row(
                      children: [
                        Container(
                          width: 40.w,
                          height: 40.w,
                          decoration: BoxDecoration(
                            color: active
                                ? BaseColor.brand
                                : BaseColor.surfaceAlt,
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Icon(
                            Icons.dry_cleaning_rounded,
                            size: 18,
                            color: active ? BaseColor.onBrand : BaseColor.inkHi,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.name,
                                style: BaseTypography.bodyStrong.copyWith(
                                  color: BaseColor.inkHi,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                s.detail,
                                style: BaseTypography.small.copyWith(
                                  color: BaseColor.inkLo,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          'Rp ${s.ratePerKg ~/ 1000}rb/kg',
                          style: BaseTypography.bodyStrong.copyWith(
                            color: BaseColor.inkHi,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              SizedBox(height: 8.h),
              MField(
                label: 'Estimasi berat',
                placeholder: 'Contoh: 4',
                controller: _weightController,
                keyboardType: TextInputType.number,
                trailing: Text(
                  'kg',
                  style: BaseTypography.small.copyWith(color: BaseColor.inkLo),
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
            onPressed: _continue,
          ),
        ),
      ],
    );
  }
}
