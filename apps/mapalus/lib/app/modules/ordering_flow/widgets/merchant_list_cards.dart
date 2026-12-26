import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// A dish: a photo with the price in a corner cut out of it, and the name below.
/// Fills the size it is given.
class DishCard extends StatelessWidget {
  const DishCard({
    super.key,
    required this.food,
    required this.shopName,
    required this.onTap,
  });

  final Product food;
  final String shopName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Pressable(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _NotchedPhoto(
              photo: _Photo(
                food.image,
                // Clear of the price.
                fallback: _Plate(food.name, at: const Alignment(0, -0.35)),
              ),
              label: _Price(food.price),
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            food.name,
            style: _name(16),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 2.h),
          Row(
            children: [
              Expanded(
                child: Text(
                  shopName,
                  style: BaseTypography.small,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: 6.w),
              MRating(food.rating),
            ],
          ),
        ],
      ),
    );
  }
}

/// A product on a shop's menu, with [stepper] to order it. Search results have none: a tap opens them.
class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.product,
    required this.onTap,
    this.stepper,
  });

  final Product product;
  final VoidCallback onTap;
  final Widget? stepper;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Pressable(
            onTap: onTap,
            child: Row(
              children: [
                _ProductThumb(product),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: _name(16),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (product.description.isNotEmpty)
                        Text(
                          product.description,
                          style: BaseTypography.small,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      SizedBox(height: 4.h),
                      Wrap(
                        spacing: 10.w,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _Price(product.price),
                          MRating(product.rating),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (stepper != null) ...[
          SizedBox(width: 8.w),
          // As wide as the open stepper, so the name stays put when it opens.
          SizedBox(
            width: 82.w,
            child: Align(alignment: Alignment.centerRight, child: stepper),
          ),
        ],
      ],
    );
  }
}

/// A product in the basket: what it costs in all, with [stepper] to change how many.
class BasketRow extends StatelessWidget {
  const BasketRow({
    super.key,
    required this.order,
    required this.stepper,
    required this.onRemove,
  });

  final ProductOrder order;
  final Widget stepper;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final product = order.product;
    return Row(
      children: [
        _ProductThumb(product),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: _name(16),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                '${product.price.formatNumberToCurrency()} / '
                '${product.unit?.translate ?? 'item'}',
                style: BaseTypography.small,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 4.h),
              _Price(lineTotal(order.quantity, product.price)),
            ],
          ),
        ),
        SizedBox(width: 8.w),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Semantics(
              button: true,
              label: 'Hapus ${product.name}',
              child: GestureDetector(
                onTap: onRemove,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 6.h, 6.w, 10.h),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    size: 18.sp,
                    color: BaseColor.inkLo,
                  ),
                ),
              ),
            ),
            stepper,
          ],
        ),
      ],
    );
  }
}

/// The name of the shop whose menu this is, with its rating and hours.
class ShopHeader extends StatelessWidget {
  const ShopHeader(this.shop, {super.key});

  final Partner shop;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        shop.name,
        style: _name(24),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      SizedBox(height: 4.h),
      _ShopFacts(shop),
    ],
  );
}

/// A shop: a small photo beside its name, menu, rating and hours.
class OutletRow extends StatelessWidget {
  const OutletRow({
    super.key,
    required this.shop,
    required this.menu,
    required this.onTap,
  });

  final Partner shop;

  /// Names of what the shop sells.
  final List<String> menu;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Pressable(
      onTap: onTap,
      child: Row(
        children: [
          _Thumb(shop.image, fallback: _Awning(shop.name)),
          SizedBox(width: 12.w),
          Expanded(child: _ShopText(shop, menu)),
        ],
      ),
    );
  }
}

/// Search result: the products found at one shop, under that shop's name.
class FoundMenu extends ConsumerWidget {
  const FoundMenu({
    super.key,
    required this.shop,
    required this.products,
    required this.onShop,
    required this.onProduct,
  });

  final Partner shop;
  final List<Product> products;
  final VoidCallback onShop;
  final ValueChanged<Product> onProduct;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        button: true,
        child: InkWell(
          onTap: onShop,
          borderRadius: BorderRadius.circular(8.r),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 10.h),
            child: Row(
              children: [
                Icon(
                  Icons.storefront_rounded,
                  size: 16.sp,
                  color: BaseColor.inkLo,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    shop.name,
                    style: BaseTypography.bodyStrong,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_kmTo(shop, ref) case final km?) ...[
                  SizedBox(width: 8.w),
                  _Distance(km),
                ],
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18.sp,
                  color: BaseColor.inkLo,
                ),
              ],
            ),
          ),
        ),
      ),
      for (final (i, product) in products.indexed) ...[
        if (i > 0) SizedBox(height: 12.h),
        MenuRow(product: product, onTap: () => onProduct(product)),
      ],
    ],
  );
}

/// Search result: a shop. A filled card with a round photo, so it is not taken for a product.
class FoundShop extends StatelessWidget {
  const FoundShop({
    super.key,
    required this.shop,
    required this.menu,
    required this.onTap,
  });

  final Partner shop;

  /// Names of what the shop sells.
  final List<String> menu;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MCard(
    onTap: onTap,
    padding: EdgeInsets.all(12.w),
    child: Row(
      children: [
        ClipOval(
          child: SizedBox.square(
            dimension: 56.w,
            child: _Photo(shop.image, fallback: _Awning(shop.name)),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(child: _ShopText(shop, menu)),
        SizedBox(width: 8.w),
        Icon(Icons.arrow_forward_rounded, size: 18.sp, color: BaseColor.brand),
      ],
    ),
  );
}

class _ShopText extends StatelessWidget {
  const _ShopText(this.shop, this.menu);

  final Partner shop;
  final List<String> menu;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        shop.name,
        style: _name(16),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      SizedBox(height: 2.h),
      _MenuLine(menu),
      SizedBox(height: 4.h),
      _ShopFacts(shop),
    ],
  );
}

TextStyle _name(double size) => BaseTypography.displayMd.copyWith(
  fontSize: size.sp,
  fontWeight: FontWeight.w400,
  height: 1.25,
  letterSpacing: -0.3,
);

class _Price extends StatelessWidget {
  const _Price(this.price);

  final double price;

  @override
  Widget build(BuildContext context) => Text(
    price.formatNumberToCurrency(),
    style: BaseTypography.small.copyWith(
      color: BaseColor.brand,
      fontWeight: FontWeight.w700,
    ),
    maxLines: 1,
  );
}

class _MenuLine extends StatelessWidget {
  const _MenuLine(this.menu);

  final List<String> menu;

  @override
  Widget build(BuildContext context) => Text(
    menu.join(', '),
    style: BaseTypography.small.copyWith(color: BaseColor.ink),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );
}

/// Rating, distance and hours. Goes on to a second line where large text needs it.
class _ShopFacts extends ConsumerWidget {
  const _ShopFacts(this.shop);

  final Partner shop;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Wrap(
    spacing: 8.w,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      MRating(shop.rating),
      if (_kmTo(shop, ref) case final km?) _Distance(km),
      if (shop.openHour.isNotEmpty && shop.closeHour.isNotEmpty)
        Text(
          '${shop.openHour} – ${shop.closeHour}',
          style: BaseTypography.small,
        ),
    ],
  );
}

/// From the customer to [shop]. Null when either place is not known.
double? _kmTo(Partner shop, WidgetRef ref) =>
    switch (ref.watch(myLocationProvider).value) {
      final me? => shop.distanceKmTo(me),
      null => null,
    };

class _Distance extends StatelessWidget {
  const _Distance(this.km);

  final double km;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.place_outlined, size: 14.sp, color: BaseColor.inkLo),
      SizedBox(width: 3.w),
      Text(Utils.formatDistance(km), style: BaseTypography.small),
    ],
  );
}

/// Sinks a little under the finger, because ink would be hidden behind the photo.
class _Pressable extends StatefulWidget {
  const _Pressable({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return InkWell(
      onTap: widget.onTap,
      onHighlightChanged: (down) => setState(() => _down = down),
      splashFactory: NoSplash.splashFactory,
      highlightColor: BaseColor.transparent,
      borderRadius: BorderRadius.circular(16.r),
      child: AnimatedScale(
        scale: _down && !still ? 0.97 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo(this.url, {required this.fallback});

  final String url;

  /// Shown while there is no photo.
  final Widget fallback;

  @override
  Widget build(BuildContext context) => url.isEmpty
      ? fallback
      : CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          placeholder: (_, _) => const ColoredBox(color: BaseColor.surface),
          errorWidget: (_, _, _) => fallback,
        );
}

class _Thumb extends StatelessWidget {
  const _Thumb(this.url, {required this.fallback});

  final String url;
  final Widget fallback;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12.r),
    child: SizedBox.square(
      dimension: 72.w,
      child: _Photo(url, fallback: fallback),
    ),
  );
}

class _ProductThumb extends StatelessWidget {
  const _ProductThumb(this.product);

  final Product product;

  @override
  Widget build(BuildContext context) => _Thumb(
    product.image,
    fallback: product.type == ProductType.food
        ? _Plate(product.name)
        : ColoredBox(
            color: _clothOf(product.name),
            child: Center(
              child: _Initial(product.name, size: 28.w, color: BaseColor.inkHi),
            ),
          ),
  );
}

/// [photo] with its lower left corner cut out for [label]. Needs [BaseColor.canvas] behind it.
class _NotchedPhoto extends StatelessWidget {
  const _NotchedPhoto({required this.photo, required this.label});

  final Widget photo;
  final Widget label;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ClipRRect(borderRadius: BorderRadius.circular(16.r), child: photo),
      Positioned(
        left: 0,
        right: 12.r,
        bottom: 0,
        child: Align(
          alignment: Alignment.bottomLeft,
          heightFactor: 1,
          child: CustomPaint(
            painter: _NotchPainter(10.r),
            child: Padding(
              padding: EdgeInsets.fromLTRB(0, 6.h, 10.w, 2.h),
              // A long price or large text shrinks, it is never cut off.
              child: FittedBox(fit: BoxFit.scaleDown, child: label),
            ),
          ),
        ),
      ),
    ],
  );
}

class _NotchPainter extends CustomPainter {
  const _NotchPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(radius);
    final Size(width: w, height: h) = size;
    // One pixel past the edges, so no line of the photo shows there.
    canvas.drawPath(
      Path()
        ..moveTo(-1, h + 1)
        ..lineTo(-1, -radius)
        ..lineTo(0, -radius)
        ..arcToPoint(Offset(radius, 0), radius: r, clockwise: false)
        ..lineTo(w - radius, 0)
        ..arcToPoint(Offset(w, radius), radius: r)
        ..lineTo(w, h - radius)
        ..arcToPoint(Offset(w + radius, h), radius: r, clockwise: false)
        ..lineTo(w + radius, h + 1)
        ..close(),
      Paint()..color = BaseColor.canvas,
    );
  }

  @override
  bool shouldRepaint(_NotchPainter old) => old.radius != radius;
}

// ── Without a photo ───────────────────────────────────────────────────────────

/// Chili, turmeric, pandan, sea and coffee.
const _cloths = [
  Color(0xFF7A2E22),
  Color(0xFF8A5A14),
  Color(0xFF35523F),
  Color(0xFF2C4A57),
  Color(0xFF55402F),
];

/// The same name always gets the same colour.
Color _clothOf(String name) =>
    _cloths[name.codeUnits.fold(0, (sum, unit) => sum + unit) % _cloths.length];

/// Most shops are called "Warung something", so the initial is that of the something.
final _kindOfShop = RegExp(
  r'^(warung|rumah makan|rumah kopi|rm|toko|kedai|laundry)\s+(?=\S)',
  caseSensitive: false,
);

class _Initial extends StatelessWidget {
  const _Initial(this.name, {required this.size, required this.color});

  final String name;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Text(
      name
          .trim()
          .replaceFirst(_kindOfShop, '')
          .characters
          .take(1)
          .toString()
          .toUpperCase(),
      textScaler: TextScaler.noScaling,
      style: BaseTypography.displayMd.copyWith(
        fontSize: size,
        height: 1,
        color: color,
      ),
    ),
  );
}

/// A porcelain plate with the dish's initial, on a coloured cloth.
class _Plate extends StatelessWidget {
  const _Plate(this.name, {this.at = Alignment.center});

  final String name;
  final Alignment at;

  @override
  Widget build(BuildContext context) {
    final cloth = _clothOf(name);
    return ColoredBox(
      color: cloth,
      child: LayoutBuilder(
        builder: (_, box) {
          final plate = box.biggest.shortestSide * 0.66;
          return Align(
            alignment: at,
            child: Container(
              width: plate,
              height: plate,
              padding: EdgeInsets.all(plate * 0.13),
              decoration: const BoxDecoration(
                color: BaseColor.inkHi,
                shape: BoxShape.circle,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: cloth.withValues(alpha: 0.35)),
                ),
                child: Center(
                  child: _Initial(name, size: plate * 0.36, color: cloth),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A striped warung awning over the shop's initial.
class _Awning extends StatelessWidget {
  const _Awning(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final cloth = _clothOf(name);
    return ColoredBox(
      color: cloth,
      child: LayoutBuilder(
        builder: (_, box) => CustomPaint(
          painter: _AwningPainter(Color.lerp(cloth, BaseColor.inkHi, 0.25)!),
          child: Align(
            alignment: const Alignment(0, 0.55),
            child: _Initial(
              name,
              size: box.maxHeight * 0.38,
              color: BaseColor.inkHi,
            ),
          ),
        ),
      ),
    );
  }
}

class _AwningPainter extends CustomPainter {
  const _AwningPainter(this.stripe);

  final Color stripe;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 7; // Odd, so both ends have the same colour.
    final width = size.width / count;
    final drop = size.height * 0.3;
    for (var i = 0; i < count; i++) {
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          i * width,
          0,
          (i + 1) * width,
          drop,
          bottomLeft: Radius.circular(width / 2),
          bottomRight: Radius.circular(width / 2),
        ),
        Paint()..color = i.isEven ? BaseColor.inkHi : stripe,
      );
    }
  }

  @override
  bool shouldRepaint(_AwningPainter old) => old.stripe != stripe;
}
