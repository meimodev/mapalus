import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Pesanan — Rating. Maps to `screens-pesanan-profil.jsx` ScrOrderRate.
/// Sent with [OrderRepo.rateOrder],
/// the live delivered→finished transition (ADR-0005): rating the order is the
/// consumer's confirm-receipt, which also stamps the order `finished`.
class OrderRatingScreen extends ConsumerStatefulWidget {
  const OrderRatingScreen({super.key, this.order});

  final OrderApp? order;

  @override
  ConsumerState<OrderRatingScreen> createState() => _OrderRatingScreenState();
}

class _OrderRatingScreenState extends ConsumerState<OrderRatingScreen> {
  /// Stars by product id. The order needs at least one, the kurir needs none (0).
  final Map<String, int> _productStars = {};
  int _driverStars = 0;
  final Set<int> _tags = {};
  bool _sending = false;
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

  bool get _hasDriver => widget.order?.driverId.isNotEmpty ?? false;

  Future<void> _submit() async {
    final order = widget.order;
    if (order == null) return;
    setState(() => _sending = true);
    final sent = await tryOrTell(
      context,
      () => ref
          .read(orderRepoProvider)
          .rateOrder(
            order.id,
            productRates: _productStars,
            driverRate: _hasDriver ? _driverStars.toDouble() : 0,
            tags: [for (final i in _tags) _quickTags[i]],
            message: _reviewController.text.trim(),
          ),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (!sent) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Terima kasih atas ulasanmu')));
    await Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final merchant = widget.order?.partnerName.isNotEmpty == true
        ? widget.order!.partnerName
        : 'Merchant';
    final products = [
      for (final line in widget.order?.products ?? const <ProductOrder>[])
        line.product,
    ];

    return Scaffold(
      backgroundColor: context.colors.canvas,
      appBar: const MAppBar(title: ''),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 32.h),
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bagaimana pesananmu?', style: context.text.displayMd),
                SizedBox(height: 6.h),
                Text(
                  '$merchant · ${products.length} item',
                  style: context.text.body.copyWith(
                    color: context.colors.inkLo,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),

          // ── Product ratings ────────────────────────────────────
          MCard(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rating untuk setiap item',
                  style: context.text.bodyStrong.copyWith(
                    color: context.colors.inkHi,
                  ),
                ),
                SizedBox(height: 4.h),
                for (final product in products)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 4.h),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            style: context.text.body.copyWith(
                              color: context.colors.ink,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        _Stars(
                          subject: product.name,
                          value: _productStars[product.id] ?? 0,
                          size: 28,
                          onChanged: (v) =>
                              setState(() => _productStars[product.id] = v),
                        ),
                      ],
                    ),
                  ),
                SizedBox(height: 10.h),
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
          if (_hasDriver)
            MCard(
              padding: EdgeInsets.all(16.w),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36.w,
                        height: 36.w,
                        decoration: BoxDecoration(
                          color: context.colors.surfaceHi,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.delivery_dining_rounded,
                          size: 18.sp,
                          color: context.colors.inkHi,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.order!.driverName.isEmpty
                                  ? 'Kurir'
                                  : widget.order!.driverName,
                              style: context.text.bodyStrong.copyWith(
                                color: context.colors.inkHi,
                              ),
                            ),
                            Text(
                              'Kurir kamu',
                              style: context.text.caption.copyWith(
                                color: context.colors.inkLo,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  _Stars(
                    subject: 'kurir',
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
                  loading: _sending,
                  onPressed: _sending || _productStars.isEmpty ? null : _submit,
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
  const _Stars({
    required this.subject,
    required this.value,
    required this.onChanged,
    this.size = 32,
  });

  /// What the stars are for, read out by a screen reader.
  final String subject;
  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Semantics(
            button: true,
            selected: i == value,
            label: '$i bintang untuk $subject',
            child: GestureDetector(
              onTap: () => onChanged(i),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 8.h),
                child: Icon(
                  i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: size.sp,
                  color: i <= value
                      ? context.colors.brandInk
                      : context.colors.borderStrong,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
