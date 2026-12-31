import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_messaging/firebase_messaging.dart'
    show FirebaseMessaging;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart' show ThemeMode;
import 'package:google_sign_in/google_sign_in.dart' show GoogleSignIn;
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:smart_auth/smart_auth.dart' show SmartAuth;
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

part 'providers.g.dart';

// The login and the live streams must outlive any one screen, so these are kept alive.

// --- Service Providers ---

@Riverpod(keepAlive: true)
SupabaseService supabaseService(Ref ref) {
  return SupabaseService(
    Supabase.instance.client,
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.database),
  );
}

@riverpod
LocalStorageService localStorageService(Ref ref) {
  return LocalStorageService(
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.localStorage),
  );
}

@riverpod
OnlineStorageService onlineStorageService(Ref ref) {
  return OnlineStorageService(
    Supabase.instance.client,
    ref.watch(supabaseServiceProvider),
  );
}

@riverpod
LoggingService loggingService(Ref ref) {
  return LoggingService();
}

/// Light, dark or like the phone, as chosen on this phone.
@Riverpod(keepAlive: true)
class CurrentThemeMode extends _$CurrentThemeMode {
  @override
  ThemeMode build() => ref.watch(localStorageServiceProvider).readThemeMode();

  Future<void> choose(ThemeMode mode) {
    state = mode;
    return ref.read(localStorageServiceProvider).saveThemeMode(mode);
  }
}

// --- Repo Providers ---

@riverpod
AppRepo appRepo(Ref ref) {
  return AppRepo(
    ref.watch(supabaseServiceProvider),
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.general),
  );
}

@Riverpod(keepAlive: true)
AuthRepo authRepo(Ref ref) {
  final repo = AuthRepo(
    FirebaseAuth.instance,
    ref.watch(supabaseServiceProvider),
    ref.watch(localStorageServiceProvider),
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.auth),
    google: kIsWeb ? null : GoogleSignIn.instance,
  );
  ref.onDispose(repo.dispose);
  return repo;
}

/// Lets them pick the number of a SIM in this phone, `+62…`. Empty if they pick none. Null if the phone
/// cannot tell: an iPhone never can, and many SIMs do not know their own number.
@riverpod
Future<String?> Function() pickSimNumber(Ref ref) => () async {
  if (defaultTargetPlatform != TargetPlatform.android) return null;
  final picked = await SmartAuth.instance.requestPhoneNumberHint();
  if (picked.isCanceled) return '';
  final number = picked.data;
  if (number == null) return null;
  final foreign = number.startsWith('+') && !number.startsWith('+62');
  return !foreign && number.isValidIdMobileNational
      ? number.phoneCleanUseCountryCode
      : '';
};

@Riverpod(keepAlive: true)
UserRepo userRepo(Ref ref) {
  final repo = UserRepo(
    ref.watch(supabaseServiceProvider),
    ref.watch(authRepoProvider),
    ref.watch(localStorageServiceProvider),
    ref.watch(onlineStorageServiceProvider),
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.auth),
  );
  ref.onDispose(repo.dispose);
  return repo;
}

/// For the phone apps only; the admin console has no notifications.
@Riverpod(keepAlive: true)
PushService pushService(Ref ref) {
  final service = PushService(
    FirebaseMessaging.instance,
    ref.watch(userRepoProvider),
    ref.watch(supabaseServiceProvider),
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.messaging),
  );
  ref.onDispose(service.dispose);
  return service;
}

/// Where the user is in signing in; see [SessionStatus].
@Riverpod(keepAlive: true)
class CurrentSession extends _$CurrentSession {
  @override
  Session build() {
    final repo = ref.watch(userRepoProvider);
    final sub = repo.sessionStream.listen((session) => state = session);
    ref.onDispose(sub.cancel);
    return repo.session;
  }
}

/// The single source of truth for "who is signed in". `null` ⇒ Tamu (guest). Known at once from
/// local storage, so gates can decide at tap time.
@Riverpod(keepAlive: true)
UserApp? currentUser(Ref ref) => ref.watch(currentSessionProvider).user;

@riverpod
OrderRepo orderRepo(Ref ref) {
  return OrderRepo(
    db: ref.watch(supabaseServiceProvider),
    localStorageService: ref.watch(localStorageServiceProvider),
  );
}

@riverpod
ProductRepo productRepo(Ref ref) {
  return ProductRepo(
    ref.watch(supabaseServiceProvider),
    ref.watch(onlineStorageServiceProvider),
  );
}

@riverpod
PartnerRepo partnerRepo(Ref ref) {
  return PartnerRepo(
    ref.watch(supabaseServiceProvider),
    ref.watch(onlineStorageServiceProvider),
  );
}

@riverpod
DriverRepo driverRepo(Ref ref) => DriverRepo(
  ref.watch(supabaseServiceProvider),
  ref.watch(onlineStorageServiceProvider),
);

@riverpod
LocationRepo locationRepo(Ref ref) => LocationRepo.instance;

@riverpod
BalanceRepo balanceRepo(Ref ref) => BalanceRepo(
  ref.watch(supabaseServiceProvider),
  ref.watch(onlineStorageServiceProvider),
);

@riverpod
VoucherRepo voucherRepo(Ref ref) =>
    VoucherRepo(ref.watch(supabaseServiceProvider));

@riverpod
AddressRepo addressRepo(Ref ref) =>
    AddressRepo(ref.watch(supabaseServiceProvider));

/// A user's saved addresses, keyed by [userId]. Re-fetch by invalidating.
@riverpod
Future<List<SavedAddress>> userAddresses(Ref ref, String userId) {
  return ref.watch(addressRepoProvider).listForUser(userId);
}

/// The vouchers a user can still use, keyed by [userId] so another user never sees them.
@riverpod
Future<List<Voucher>> userVouchers(Ref ref, String userId) {
  return ref.watch(voucherRepoProvider).listMine();
}

@riverpod
NotificationRepo notificationRepo(Ref ref) =>
    NotificationRepo(ref.watch(supabaseServiceProvider));
