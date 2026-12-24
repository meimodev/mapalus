import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Null when nobody is signed in, otherwise whether the account is in the `admins` table. An error
/// means it could not be asked, not "no". The database checks every admin action by itself; this only
/// decides what to show.
final adminAccessProvider = FutureProvider<bool?>((ref) {
  final (uid, status, error) = ref.watch(
    currentSessionProvider.select((s) => (s.account?.uid, s.status, s.error)),
  );
  return switch (status) {
    // An admin needs no profile and no verified email, so any signed-in state may ask.
    SessionStatus.loading => Completer<bool?>().future,
    SessionStatus.failed => Future.error(error!),
    SessionStatus.guest => null,
    _ => uid == null ? null : ref.watch(userRepoProvider).isAdmin(),
  };
});
