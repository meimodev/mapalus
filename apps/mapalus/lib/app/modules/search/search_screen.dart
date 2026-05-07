import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Search tab — Mapalus Revamp screens.html (ScrSearch).
///
/// Pill search bar + filter chips + populer results list with brand-coloured
/// type label.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.embeddedInTab = true});

  /// True when this screen is embedded as a tab page; renders without an
  /// app bar (the tab host owns the header). False when pushed as a route.
  final bool embeddedInTab;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  int _filter = 0;

  static const _filters = ['Semua', 'Makanan', 'Belanja', 'Laundry', 'Rute'];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: widget.embeddedInTab
          ? null
          : const MAppBar(showBack: true, title: ''),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.only(bottom: 120.h),
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
              child: Row(
                children: [
                  if (!widget.embeddedInTab) ...[
                    const MCircleBack(),
                    SizedBox(width: 10.w),
                  ],
                  Expanded(
                    child: MSearch(
                      controller: _controller,
                      placeholder: 'Cari di Mapalus',
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 36.h,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, _) => SizedBox(width: 8.w),
                itemBuilder: (_, i) => MChip(
                  label: _filters[i],
                  active: i == _filter,
                  onTap: () => setState(() => _filter = i),
                ),
              ),
            ),
            const MSectionHeader(label: 'Hasil populer'),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: const Column(
                children: [
                  _ResultRow(
                    type: 'Makanan',
                    name: 'Tinutuan Komplit',
                    detail: 'Warung Tinutuan Megamas · Rp 32.000',
                    icon: Icons.restaurant_rounded,
                  ),
                  _ResultRow(
                    type: 'Toko',
                    name: 'RM Wakeke Ibu Lin',
                    detail: 'Seafood · 2.4 km',
                    icon: Icons.storefront_rounded,
                  ),
                  _ResultRow(
                    type: 'Makanan',
                    name: 'Cakalang Fufu Suwir',
                    detail: 'Dapur Mama Maya · Rp 45.000',
                    icon: Icons.set_meal_rounded,
                  ),
                  _ResultRow(
                    type: 'Pencarian',
                    name: 'tinutuan goreng',
                    detail: 'Pencarian terbaru',
                    icon: Icons.access_time_rounded,
                    last: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.type,
    required this.name,
    required this.detail,
    required this.icon,
    this.last = false,
  });

  final String type;
  final String name;
  final String detail;
  final IconData icon;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 14.h),
      decoration: last
          ? null
          : const BoxDecoration(
              border: Border(bottom: BorderSide(color: BaseColor.border)),
            ),
      child: Row(
        children: [
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: BaseColor.surfaceAlt,
              borderRadius: BorderRadius.circular(10.r),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18.sp, color: BaseColor.inkLo),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type.toUpperCase(),
                  style: BaseTypography.overline.copyWith(
                    color: BaseColor.brand,
                    fontSize: 11.sp,
                    letterSpacing: 0.6,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  name,
                  style: BaseTypography.bodyStrong.copyWith(fontSize: 14.sp),
                ),
                SizedBox(height: 2.h),
                Text(detail, style: BaseTypography.caption),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_rounded,
            size: 16.sp,
            color: BaseColor.inkLo,
          ),
        ],
      ),
    );
  }
}
