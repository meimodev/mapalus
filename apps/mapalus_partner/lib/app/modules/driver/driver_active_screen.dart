import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Active trip per `design/screens-partner.jsx` ScrDriverActive. Dummy data.
class DriverActiveScreen extends ConsumerWidget {
  const DriverActiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: context.colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            MAppBar(title: 'Trip aktif', onBack: () => context.pop()),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  BaseSize.w16,
                  0,
                  BaseSize.w16,
                  BaseSize.h16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MBadge(
                      label: 'Menuju penjemputan',
                      tone: MBadgeTone.brand,
                    ),
                    Gap.h12,
                    Text('Roy, ETA 6 menit', style: context.text.displayMd),
                    Gap.h6,
                    Text(
                      'Trip #MPL-T-882 · Megamas → Tomohon',
                      style: context.text.small.copyWith(
                        color: context.colors.inkLo,
                      ),
                    ),
                    Gap.h16,
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'JEMPUT PENUMPANG',
                            style: context.text.overline.copyWith(
                              color: context.colors.brandInk,
                            ),
                          ),
                          Gap.h8,
                          Text(
                            'Jl. Piere Tendean, Megamas Blok B-12',
                            style: context.text.h3.copyWith(
                              color: context.colors.inkHi,
                            ),
                          ),
                          Gap.h6,
                          Text(
                            'Patokan: depan minimarket, lt. 2',
                            style: context.text.bodyMedium.copyWith(
                              color: context.colors.inkLo,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Gap.h12,
                    _Card(
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.colors.surfaceHi,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'RP',
                              style: context.text.bodyStrong.copyWith(
                                color: context.colors.inkHi,
                              ),
                            ),
                          ),
                          Gap.w12,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Reza Pratama · 2 pax',
                                  style: context.text.bodyStrong.copyWith(
                                    color: context.colors.inkHi,
                                  ),
                                ),
                                Gap.h4,
                                Text(
                                  'Rp 145.000 · Tunai',
                                  style: context.text.small.copyWith(
                                    color: context.colors.inkLo,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.colors.brand,
                            ),
                            child: Icon(
                              Icons.phone_rounded,
                              size: 18,
                              color: context.colors.onBrand,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Gap.h12,
                    MButton(
                      label: 'Buka Google Maps',
                      variant: MButtonVariant.secondary,
                      full: true,
                      leading: const Icon(Icons.map_rounded, size: 18),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                BaseSize.w16,
                0,
                BaseSize.w16,
                BaseSize.h24,
              ),
              child: MSwipeToConfirm(
                label: 'Geser untuk jemput penumpang',
                onConfirmed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Penumpang dijemput.')),
                  );
                  context.pop();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(BaseSize.w16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(BaseSize.radiusLg),
        border: Border.all(color: context.colors.border),
      ),
      child: child,
    );
  }
}
