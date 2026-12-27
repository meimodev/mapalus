import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

// The sizes follow the tabs, DishCard and OutletRow, so nothing jumps when those arrive.

class LoadingTabs extends StatelessWidget {
  const LoadingTabs({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat kategori',
    child: ListView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      children: [
        for (final width in const [44, 38, 58, 34, 50])
          Padding(
            padding: EdgeInsets.only(right: 24.w),
            child: Center(child: MSkeleton(width: width.w, height: 12)),
          ),
      ],
    ),
  );
}

class LoadingDishes extends StatelessWidget {
  const LoadingDishes({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat makanan',
    child: ExcludeSemantics(
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        itemCount: 3,
        separatorBuilder: (_, _) => SizedBox(width: 14.w),
        itemBuilder: (_, _) => SizedBox(
          width: 172.w,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: MSkeleton(
                  height: null,
                  radius: 16,
                  child: Center(child: MLoading()),
                ),
              ),
              SizedBox(height: 14.h),
              MSkeleton(width: 120.w, height: 14),
              SizedBox(height: 8.h),
              MSkeleton(width: 84.w, height: 10),
              SizedBox(height: 11.h),
              MSkeleton(width: 60.w, height: 12),
              SizedBox(height: 4.h),
            ],
          ),
        ),
      ),
    ),
  );
}

class LoadingShops extends StatelessWidget {
  const LoadingShops({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat tempat',
    child: Column(
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) Divider(height: 29.h, color: context.colors.border),
          Row(
            children: [
              SizedBox.square(
                dimension: 72.w,
                child: const MSkeleton(height: null, radius: 12),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MSkeleton(width: 140.w, height: 14),
                    SizedBox(height: 9.h),
                    MSkeleton(width: 200.w, height: 10),
                    SizedBox(height: 9.h),
                    MSkeleton(width: 96.w, height: 10),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}
