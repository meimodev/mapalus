import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'order_detail_controller.dart';

/// Pesanan — Rating. Maps to `screens-pesanan-profil.jsx` ScrOrderRate.
/// Persists a [Rating] on the order via [OrderDetailNotifier.onRateOrder],
/// the live delivered→finished transition (ADR-0005): rating the order is the
/// consumer's confirm-receipt, which also stamps the order `finished`.
class OrderRatingScreen extends ConsumerStatefulWidget {
  const OrderRatingScreen({super.key, this.order});

  final OrderApp? order;

  @override
  ConsumerState<OrderRatingScreen> createState() => _OrderRatingScreenState();
}

class _OrderRatingScreenState extends ConsumerState<OrderRatingScreen> {
  int _merchantStars = 4;
  int _driverStars = 5;
  final Set<int> _tags = {0, 2};
  final _reviewController = TextEditingController();

  static const _quickTags = [
    'Rasa enak',
    'Porsi pas',
    'Kemasan rapi',
    'Tepat waktu',
  ];

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  void _submit() {
    final order = widget.order;
    if (order != null) {
      ref
          .read(orderDetailProvider(order).notifier)
          .onRateOrder(
            order,
            merchantRate: _merchantStars.toDouble(),
            driverRate: _driverStars.toDouble(),
            tags: [for (final i in _tags) _quickTags[i]],
            message: _reviewController.text.trim(),
          );
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Terima kasih atas ulasanmu')));
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final merchant = widget.order?.partnerName.isNotEmpty == true
        ? widget.order!.partnerName
        : 'Merchant';
    final items = widget.order?.products.length ?? 0;

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: ''),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 32.h),
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bagaimana pesananmu?', style: BaseTypography.displayMd),
                SizedBox(height: 6.h),
                Text(
                  '$merchant · $items item',
                  style: BaseTypography.body.copyWith(color: BaseColor.inkLo),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),

          // ── Merchant rating ────────────────────────────────────
          MCard(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rating untuk merchant',
                  style: BaseTypography.bodyStrong.copyWith(
                    color: BaseColor.inkHi,
                  ),
                ),
                SizedBox(height: 12.h),
                _Stars(
                  value: _merchantStars,
                  size: 36,
                  onChanged: (v) => setState(() => _merchantStars = v),
                ),
                SizedBox(height: 14.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: [
                    for (var i = 0; i < _quickTags.length; i++)
                      MChip(
                        label: _quickTags[i],
                        active: _tags.contains(i),
                        onTap: () => setState(
                          () => _tags.contains(i)
                              ? _tags.remove(i)
                              : _tags.add(i),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),

          // ── Driver rating ──────────────────────────────────────
          MCard(
            padding: EdgeInsets.all(16.w),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 36.w,
                      height: 36.w,
                      decoration: const BoxDecoration(
                        color: BaseColor.surfaceHi,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'RT',
                        style: BaseTypography.bodyStrong.copyWith(
                          color: BaseColor.inkHi,
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Roy Tampilang',
                            style: BaseTypography.bodyStrong.copyWith(
                              color: BaseColor.inkHi,
                            ),
                          ),
                          Text(
                            'Driver kamu',
                            style: BaseTypography.caption.copyWith(
                              color: BaseColor.inkLo,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                _Stars(
                  value: _driverStars,
                  size: 32,
                  onChanged: (v) => setState(() => _driverStars = v),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),

          MField(
            controller: _reviewController,
            label: 'Tulis ulasan (opsional)',
            placeholder: 'Ceritakan pengalaman pesanmu',
            multiline: true,
          ),
          SizedBox(height: 20.h),

          Row(
            children: [
              Expanded(
                child: MButton(
                  full: true,
                  size: MButtonSize.lg,
                  variant: MButtonVariant.tertiary,
                  label: 'Lewati',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: MButton(
                  full: true,
                  size: MButtonSize.lg,
                  label: 'Kirim ulasan',
                  onPressed: _submit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.value, required this.onChanged, this.size = 32});

  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 1; i <= 5; i++)
          GestureDetector(
            onTap: () => onChanged(i),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 3.w),
              child: Icon(
                i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                size: size.sp,
                color: i <= value ? BaseColor.brand : BaseColor.borderStrong,
              ),
            ),
          ),
      ],
    );
  }
}
