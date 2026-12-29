import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';
import 'admin_auth.dart';

/// The console's own look on the shared login, with Google only. No sign-up: admins are added by
/// hand. The router leaves this screen once [adminAccessProvider] says yes.
class AdminSignInScreen extends ConsumerWidget {
  const AdminSignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(signInControllerProvider);
    final controller = ref.read(signInControllerProvider.notifier);

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AdminSpace.x4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: AdminCard(
              padding: const EdgeInsets.all(AdminSpace.x6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Mapalus', style: context.adminText.display),
                  const SizedBox(height: AdminSpace.x1),
                  Text('Konsol Super Admin', style: context.adminText.small),
                  const SizedBox(height: AdminSpace.x6),
                  if (state.session.account != null)
                    ..._access(context, ref, controller)
                  else
                    ..._signIn(context, controller, state),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Signed in, but not let in (yet).
  List<Widget> _access(
    BuildContext context,
    WidgetRef ref,
    SignInController controller,
  ) {
    final access = ref.watch(adminAccessProvider);
    if (access.isLoading || access.value == true) {
      return const [Center(child: CircularProgressIndicator())];
    }
    return [
      if (access.error case final error?) ...[
        _error(context, AppException.messageOf(error)),
        const SizedBox(height: AdminSpace.x5),
        AdminButton(
          label: 'Coba lagi',
          // The profile or the admin check may have failed, and an unchanged profile re-asks nothing.
          onPressed: () async {
            await controller.retry();
            if (context.mounted) ref.invalidate(adminAccessProvider);
          },
        ),
      ] else
        _error(context, const AppException('not_admin').message),
      const SizedBox(height: AdminSpace.x3),
      AdminButton(
        label: 'Ganti akun',
        variant: AdminButtonVariant.secondary,
        onPressed: controller.startOver,
      ),
    ];
  }

  List<Widget> _signIn(
    BuildContext context,
    SignInController controller,
    SignInState state,
  ) => [
    if (state.error.isNotEmpty) ...[
      _error(context, state.error),
      const SizedBox(height: AdminSpace.x5),
    ],
    AdminButton(
      label: state.busy ? 'Memproses…' : 'Masuk dengan Google',
      onPressed: state.busy ? null : controller.signInWithGoogle,
    ),
  ];

  Widget _error(BuildContext context, String message) => Text(
    message,
    style: context.adminText.small.copyWith(color: context.colors.danger),
  );
}
