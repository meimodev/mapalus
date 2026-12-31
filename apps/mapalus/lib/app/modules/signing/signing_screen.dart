import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Returns to whatever asked for the login once somebody is signed in.
class SigningScreen extends ConsumerWidget {
  const SigningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(currentUserProvider, (before, user) {
      if (before == null && user != null && context.canPop()) context.pop();
    });
    return const SignInScreen(title: 'Masuk ke Mapalus', asksSimNumber: true);
  }
}
