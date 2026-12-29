import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// A dish: a tall photo, with its name, shop and price below. Fills the size it is given.
class DishCard extends StatelessWidget {
  const DishCard({
    super.key,
    required this.food,
    required this.shop,
    required this.onTap,
  });

  final Product food;
  final Partner shop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Pressable(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16.r),
              child: _Photo(food.image, fallback: _Plate(food.name)),
            ),
          ),
          SizedBox(height: 10.h),
          Text(
            food.name,
            style: _name(context, 17),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 2.h),
          Text(
            _nameOf(shop),
            style: context.text.small,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 6.h),
          Row(
            children: [
              // A long price or large text shrinks, it is never cut off.
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: _Price(food.price),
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
                        style: _name(context, 16),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (product.description.isNotEmpty)
                        Text(
                          product.description,
                          style: context.text.small,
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
                style: _name(context, 16),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                '${product.price.formatNumberToCurrency()} / '
                '${product.unit?.translate ?? 'item'}',
                style: context.text.small,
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
                    color: context.colors.inkLo,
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

/// The name of the shop whose menu this is, with its rating and hours. The hours open the whole week.
class ShopHeader extends StatelessWidget {
  const ShopHeader(this.shop, {super.key});

  final Partner shop;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        shop.name,
        style: _name(context, 24),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      SizedBox(height: 4.h),
      _ShopFacts(shop),
      if (shop.hasHours)
        Semantics(
          button: true,
          child: InkWell(
            onTap: () => _showSchedule(context, shop),
            borderRadius: BorderRadius.circular(8.r),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 6.h),
              child: Wrap(
                spacing: 8.w,
                children: [
                  Text(
                    'Hari ini ${shop.hoursOn(manadoTime(DateTime.now()).weekday)}',
                    style: context.text.small,
                  ),
                  Text(
                    'Lihat jadwal',
                    style: context.text.small.w600.copyWith(
                      color: context.colors.brandInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

void _showSchedule(BuildContext context, Partner shop) => showMSheet<void>(
  context: context,
  builder: (context) {
    final now = DateTime.now();
    final today = manadoTime(now).weekday;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MSheetHeader(
            title: 'Jam buka toko',
            subtitle: shop.openStatus(now),
            onClose: () => Navigator.of(context).pop(),
          ),
          for (final (i, name) in weekdayNames.indexed)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
              child: DefaultTextStyle.merge(
                style: i + 1 == today
                    ? context.text.bodyStrong
                    : context.text.body,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(i + 1 == today ? '$name (hari ini)' : name),
                    Text(shop.hoursOn(i + 1)),
                  ],
                ),
              ),
            ),
          SizedBox(height: 16.h),
        ],
      ),
    );
  },
);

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
          _Thumb(shop.image, fallback: _ShopSign(shop.name)),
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
                  color: context.colors.inkLo,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    _nameOf(shop),
                    style: context.text.bodyStrong,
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
                  color: context.colors.inkLo,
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
            child: _Photo(shop.image, fallback: _ShopSign(shop.name)),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(child: _ShopText(shop, menu)),
        SizedBox(width: 8.w),
        Icon(
          Icons.arrow_forward_rounded,
          size: 18.sp,
          color: context.colors.brand,
        ),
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
        style: _name(context, 16),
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

/// Where nothing else tells that the shop is closed.
String _nameOf(Partner shop) =>
    shop.isOpenAt(DateTime.now()) ? shop.name : 'Tutup · ${shop.name}';

TextStyle _name(BuildContext context, double size) => context.text.displayMd
    .copyWith(fontSize: size.sp, height: 1.25, letterSpacing: -0.3);

class _Price extends StatelessWidget {
  const _Price(this.price);

  final double price;

  @override
  Widget build(BuildContext context) => Text(
    price.formatNumberToCurrency(),
    style: context.text.small.w600.tabular.copyWith(
      color: context.colors.brandInk,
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
    style: context.text.small.copyWith(color: context.colors.ink),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );
}

/// Rating, distance and whether it is open. Goes on to a second line where large text needs it.
class _ShopFacts extends ConsumerWidget {
  const _ShopFacts(this.shop);

  final Partner shop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final open = shop.isOpenAt(now);
    return Wrap(
      spacing: 10.w,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        MRating(shop.rating),
        if (_kmTo(shop, ref) case final km?) _Distance(km),
        // An open shop without hours has nothing to tell.
        if (shop.hasHours || !open)
          Text(
            shop.openStatus(now),
            style: open
                ? context.text.small
                : context.text.small.w600.copyWith(
                    color: context.colors.danger,
                  ),
          ),
      ],
    );
  }
}

/// From where the order goes to [shop], or from the customer while that is not chosen.
/// Null when either place is not known.
double? _kmTo(Partner shop, WidgetRef ref) =>
    switch (ref.watch(deliveryLocationProvider) ??
    ref.watch(myLocationProvider).value) {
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
      Icon(Icons.place_outlined, size: 14.sp, color: context.colors.inkLo),
      SizedBox(width: 3.w),
      Text(Utils.formatDistance(km), style: context.text.small),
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
      highlightColor: Colors.transparent,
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
          placeholder: (_, _) => ColoredBox(color: context.colors.surface),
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
              child: _Initial(
                product.name,
                size: 28.w,
                color: context.colors.inkHi,
              ),
            ),
          ),
  );
}

// ── Without a photo ───────────────────────────────────────────────────────────

/// Chili, turmeric, pandan, sea and coffee, dark enough to sit quietly on the canvas.
const _cloths = [
  Color(0xFF4E2A25),
  Color(0xFF50401F),
  Color(0xFF2C3F34),
  Color(0xFF293C46),
  Color(0xFF41352C),
];

/// On a cloth, which is dark in every mode.
const _onCloth = Color(0xFFF5F2EC);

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
      style: context.text.displayMd.copyWith(
        fontSize: size,
        height: 1,
        color: color,
      ),
    ),
  );
}

/// The rim and well of a plate, drawn in thin lines around [child].
class _Rings extends StatelessWidget {
  const _Rings({required this.size, required this.color, required this.child});

  final double size;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    BoxDecoration ring(double alpha) => BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: color.withValues(alpha: alpha)),
    );
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.13),
      decoration: ring(0.4),
      child: DecoratedBox(
        decoration: ring(0.16),
        child: Center(child: child),
      ),
    );
  }
}

/// A plate with the dish's initial, on a coloured cloth.
class _Plate extends StatelessWidget {
  const _Plate(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _clothOf(name),
    child: LayoutBuilder(
      builder: (_, box) {
        final plate = box.biggest.shortestSide * 0.66;
        return Center(
          child: _Rings(
            size: plate,
            color: _onCloth,
            child: _Initial(name, size: plate * 0.36, color: _onCloth),
          ),
        );
      },
    ),
  );
}

/// The shop's initial, on a coloured cloth.
class _ShopSign extends StatelessWidget {
  const _ShopSign(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _clothOf(name),
    child: LayoutBuilder(
      builder: (_, box) => Center(
        child: _Initial(name, size: box.maxHeight * 0.44, color: _onCloth),
      ),
    ),
  );
}

/// An empty plate, for when there is nothing to list.
class EmptyPlate extends StatelessWidget {
  const EmptyPlate({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 32.h),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _Rings(
          size: 132.w,
          color: context.colors.inkHi,
          child: Icon(
            Icons.restaurant_rounded,
            size: 30.w,
            color: context.colors.brand,
          ),
        ),
        SizedBox(height: 28.h),
        Text(
          title,
          style: context.text.displayMd.copyWith(
            fontSize: 24.sp,
            height: 1.25,
            letterSpacing: -0.4,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 8.h),
        Text(
          subtitle,
          style: context.text.body.copyWith(color: context.colors.inkLo),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
