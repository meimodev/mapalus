import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

const _onboardingBox = 'onboarding';
const _seenKey = 'seen';

/// First-run flag. `null`/false → show onboarding once. Backed by a Hive box
/// opened in `main.bootstrap()` so reads are synchronous on cold start.
class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() {
    if (!Hive.isBoxOpen(_onboardingBox)) return true;
    return Hive.box<bool>(_onboardingBox).get(_seenKey) ?? false;
  }

  Future<void> markSeen() async {
    final box = Hive.isBoxOpen(_onboardingBox)
        ? Hive.box<bool>(_onboardingBox)
        : await Hive.openBox<bool>(_onboardingBox);
    await box.put(_seenKey, true);
    state = true;
  }
}

final onboardingSeenProvider = NotifierProvider<OnboardingNotifier, bool>(
  OnboardingNotifier.new,
);

/// Onboarding per `design/screens-consumer.jsx` ScrOnboarding.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  Future<void> _continue(
    BuildContext context,
    WidgetRef ref, {
    bool signIn = false,
  }) async {
    final router = GoRouter.of(context);
    // A login can outlive a reinstall.
    final ask = signIn && ref.read(currentUserProvider) == null;
    await ref.read(onboardingSeenProvider.notifier).markSeen();
    router.go('/');
    if (ask) unawaited(router.pushNamed(Routes.signing));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: context.colors.canvas,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Container(
                width: 72.w,
                height: 72.w,
                decoration: BoxDecoration(
                  color: context.colors.brand,
                  borderRadius: BorderRadius.circular(20.r),
                  boxShadow: [
                    BoxShadow(
                      color: context.colors.brand.withValues(alpha: 0.35),
                      blurRadius: 32,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  'M',
                  style: context.text.displayMd.copyWith(
                    color: context.colors.onBrand,
                  ),
                ),
              ),
              SizedBox(height: 32.h),
              Text('Halo, Manado.', style: context.text.displayLg),
              SizedBox(height: 14.h),
              Text(
                'Pesan makanan dari warung di sekitar kamu. Belanja, laundry, '
                'dan antar kota segera hadir.',
                style: context.text.bodyLg.copyWith(color: context.colors.ink),
              ),
              const Spacer(),
              MButton(
                label: 'Mulai sekarang',
                full: true,
                size: MButtonSize.lg,
                onPressed: () => _continue(context, ref),
              ),
              SizedBox(height: 10.h),
              MButton(
                label: 'Saya sudah punya akun',
                variant: MButtonVariant.tertiary,
                full: true,
                onPressed: () => _continue(context, ref, signIn: true),
              ),
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }
}
