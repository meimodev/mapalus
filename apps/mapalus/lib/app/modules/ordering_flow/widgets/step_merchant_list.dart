import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Food and laundry flows — Step 0. Merchant list per `design/screens-food.jsx`
/// ScrFoodList, showing the shops that sell something of [type]. Vertical
/// merchant cards (hero, name, kategori, rating, eta). Tapping a card
/// selects the merchant and advances to its menu or services. Data is repo-backed via
/// [foodProvider]; `eta` is a static estimate (unmodeled), `distance` is shown
/// only when the partner has a [Location] (else hidden).
class StepMerchantList extends ConsumerStatefulWidget {
  const StepMerchantList({
    super.key,
    required this.type,
    required this.title,
    required this.onSelect,
  });

  final ProductType type;
  final String title;

  final void Function(Partner merchant) onSelect;

  @override
  ConsumerState<StepMerchantList> createState() => _StepMerchantListState();
}

class _StepMerchantListState extends ConsumerState<StepMerchantList> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _category;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Partner> _filter(List<Partner> partners) {
    var list = partners;
    if (_category != null) {
      list = list
          .where((p) => p.category.toLowerCase() == _category!.toLowerCase())
          .toList();
    }
    if (_query.isNotEmpty) {
      list = list
          .where((p) => p.name.toLowerCase().contains(_query.toLowerCase()))
          .toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final foodAsync = ref.watch(foodProvider);

    if (foodAsync.isLoading) {
      return const LoadingWrapper(loading: true, child: SizedBox.shrink());
    }
    if (foodAsync.hasError) {
      return Padding(
        padding: EdgeInsets.all(24.w),
        child: MEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Gagal memuat merchant',
          subtitle: AppException.messageOf(foodAsync.error!),
          actionLabel: 'Coba lagi',
          onAction: () => ref.invalidate(foodProvider),
        ),
      );
    }

    final food = foodAsync.value;
    final sellers = {
      for (final product in food?.products ?? <Product>[])
        if (product.type == widget.type) product.partnerId,
    };
    final partners = [
      for (final partner in food?.partners ?? <Partner>[])
        if (sellers.contains(partner.id)) partner,
    ];
    final categories = partners
        .map((p) => p.category)
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList();
    final displayed = _filter(partners);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MAppBar(title: widget.title),
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 0),
          child: MSearch(
            controller: _searchController,
            placeholder: 'Cari merchant...',
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        SizedBox(height: 12.h),
        if (categories.isNotEmpty) ...[
          SizedBox(
            height: 36.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              itemCount: categories.length + 1,
              separatorBuilder: (_, _) => SizedBox(width: 8.w),
              itemBuilder: (_, i) {
                if (i == 0) {
                  return MChip(
                    label: 'Semua',
                    active: _category == null,
                    onTap: () => setState(() => _category = null),
                  );
                }
                final c = categories[i - 1];
                return MChip(
                  label: c,
                  active: _category == c,
                  onTap: () => setState(() => _category = c),
                );
              },
            ),
          ),
          SizedBox(height: 12.h),
        ],
        Expanded(
          child: displayed.isEmpty
              ? const MEmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'Belum ada merchant',
                  subtitle: 'Coba kategori atau kata kunci lain.',
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 12.h),
                  itemCount: displayed.length,
                  separatorBuilder: (_, _) => SizedBox(height: 12.h),
                  itemBuilder: (_, i) => _MerchantCard(
                    merchant: displayed[i],
                    onTap: () => widget.onSelect(displayed[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

class _MerchantCard extends StatelessWidget {
  const _MerchantCard({required this.merchant, required this.onTap});

  final Partner merchant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // eta is unmodeled — derive a stable estimate from id so it doesn't flicker.
    final eta = 15 + (merchant.id.hashCode.abs() % 20);

    return MCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
            child: AspectRatio(
              aspectRatio: 2.4,
              child: Container(
                color: BaseColor.surfaceAlt,
                child: merchant.image.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: merchant.image,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => const _ImgFallback(),
                        errorWidget: (_, _, _) => const _ImgFallback(),
                      )
                    : const _ImgFallback(),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(12.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  merchant.name,
                  style: BaseTypography.bodyStrong.copyWith(
                    color: BaseColor.inkHi,
                    fontSize: 15.sp,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (merchant.category.isNotEmpty) ...[
                  SizedBox(height: 4.h),
                  Text(
                    merchant.category,
                    style: BaseTypography.small.copyWith(
                      color: BaseColor.inkLo,
                    ),
                  ),
                ],
                SizedBox(height: 8.h),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 15,
                      color: BaseColor.brand,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      merchant.rating > 0
                          ? merchant.rating.toStringAsFixed(1)
                          : 'Baru',
                      style: BaseTypography.small.copyWith(
                        color: BaseColor.ink,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    const Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: BaseColor.inkLo,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      '$eta mnt',
                      style: BaseTypography.small.copyWith(
                        color: BaseColor.inkLo,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ImgFallback extends StatelessWidget {
  const _ImgFallback();

  @override
  Widget build(BuildContext context) => const Center(
    child: Icon(Icons.storefront_outlined, size: 28, color: BaseColor.inkLo),
  );
}
