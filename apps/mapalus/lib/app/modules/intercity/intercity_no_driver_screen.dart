import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Intercity "no driver" state per `design/screens-flows.jsx` ScrNoDriver.
class IntercityNoDriverScreen extends StatelessWidget {
  const IntercityNoDriverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            const MAppBar(title: ''),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 32.w),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 96.w,
                      height: 96.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.colors.warningSoft,
                      ),
                      child: Icon(
                        Icons.error_outline_rounded,
                        size: 40,
                        color: context.colors.warning,
                      ),
                    ),
                    SizedBox(height: 24.h),
                    Text(
                      'Belum ada driver tersedia',
                      style: context.text.displayMd,
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      'Maaf, saat ini semua driver sedang sibuk. Coba '
                      'jadwalkan ulang untuk waktu lain — kamu tidak akan '
                      'dikenakan biaya.',
                      style: context.text.body.copyWith(
                        color: context.colors.inkLo,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 24.h),
              child: Column(
                children: [
                  MButton(
                    label: 'Jadwalkan untuk nanti',
                    full: true,
                    size: MButtonSize.lg,
                    onPressed: () => context.pop(),
                  ),
                  SizedBox(height: 8.h),
                  MButton(
                    label: 'Batalkan pesanan',
                    variant: MButtonVariant.tertiary,
                    full: true,
                    onPressed: () => context.goNamed('home'),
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
