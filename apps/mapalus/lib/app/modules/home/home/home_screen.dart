import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ionicons/ionicons.dart';
import 'package:mapalus/app/modules/home/widgets/widgets.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(homeNotifierProvider);
    final state = asyncState.valueOrNull;

    return ScreenWrapper(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: BaseSize.w24,
        ),
        child: Column(
          children: [
            Text(
              "Mapalus",
              style: BaseTypography.displayLarge.bold.toPrimary,
            ),
            Gap.h24,
            LoadingWrapper(
              loading: state?.loading ?? true,
              child: CardUserInfoWidget(
                user: state?.user,
                onPressed: () async {
                  if (state?.user == null) {
                    await context.pushNamed(Routes.signing);
                    ref
                        .read(homeNotifierProvider.notifier)
                        .notifyUserHasChanged();
                    return;
                  }

                  await showSimpleConfirmationDialogWidget(
                    context: context,
                    action: "keluar dari akun ini",
                    onPressedPositive: () =>
                        ref.read(homeNotifierProvider.notifier).onPressedSignOut(),
                  );
                },
              ),
            ),
            Gap.h24,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                CardMenu(
                  title: "Food",
                  icon: const Icon(Ionicons.fast_food_outline),
                  onPressed: () => context.pushNamed(Routes.food),
                ),
                CardMenu(
                  title: "Groceries",
                  icon: const Icon(Ionicons.fish_outline),
                  onPressed: () => context.pushNamed(Routes.grocery),
                ),
                CardMenu(
                  title: "Laundry",
                  icon: const Icon(Ionicons.shirt_outline),
                  onPressed: () => context.pushNamed(Routes.laundry),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
