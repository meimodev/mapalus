import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Services on Beranda that cannot be ordered yet. [name] is also the route name.
enum ComingSoonService {
  grocery(
    icon: Icons.shopping_basket_rounded,
    label: 'Belanja',
    subtitle: 'Sembako & kebutuhan',
    description:
        'Beras, sayur, bumbu, dan kebutuhan rumah lainnya dari toko di '
        'sekitar kamu, diantar sampai ke rumah.',
  ),
  laundry(
    icon: Icons.dry_cleaning_rounded,
    label: 'Laundry',
    subtitle: 'Cuci, jemput, antar',
    description:
        'Cucian dijemput di rumah, dikerjakan laundry pilihan kamu, lalu '
        'diantar kembali dalam keadaan bersih.',
  ),
  intercity(
    icon: Icons.directions_car_rounded,
    label: 'Antar Kota',
    subtitle: 'Manado · Tomohon · Bitung',
    description:
        'Perjalanan dari Manado ke Tomohon, Bitung, dan kota lain di '
        'Sulawesi Utara. Kamu yang pilih tanggal dan jam berangkatnya.',
  );

  const ComingSoonService({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.description,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final String description;
}

/// What a service will do, until it can be ordered. The panel is its Beranda icon tile, enlarged.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.service});

  final ComingSoonService service;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BaseColor.canvas,
      body: SafeArea(
        child: Column(
          children: [
            const MAppBar(),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 24.h),
                children: [
                  Container(
                    height: 300.h,
                    decoration: BoxDecoration(
                      color: BaseColor.brandSoft,
                      borderRadius: BorderRadius.circular(28.r),
                    ),
                    alignment: Alignment.center,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.8, end: 1),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 450),
                      curve: Curves.easeOutCubic,
                      builder: (_, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: Icon(
                        service.icon,
                        size: 176.r,
                        color: BaseColor.brand,
                      ),
                    ),
                  ),
                  SizedBox(height: 32.h),
                  Text.rich(
                    TextSpan(
                      text: '${service.label},\n',
                      children: const [
                        TextSpan(
                          text: 'segera hadir.',
                          style: TextStyle(color: BaseColor.brand),
                        ),
                      ],
                    ),
                    style: BaseTypography.displayLg,
                  ),
                  SizedBox(height: 14.h),
                  Text(
                    service.description,
                    style: BaseTypography.bodyLg.copyWith(color: BaseColor.ink),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 24.h),
              child: MButton(
                label: 'Kembali ke Beranda',
                variant: MButtonVariant.secondary,
                full: true,
                size: MButtonSize.lg,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
