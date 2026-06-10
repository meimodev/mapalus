import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

// --- Service Providers ---

// --- Service Providers ---

@riverpod
FirestoreService firestoreService(Ref ref) {
  return FirestoreService(
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.firestore),
  );
}

@riverpod
LocalStorageService localStorageService(Ref ref) {
  return LocalStorageService(
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.localStorage),
  );
}

@riverpod
NotificationService notificationService(Ref ref) {
  return NotificationService(
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.functions),
  );
}

@riverpod
OnlineStorageService onlineStorageService(Ref ref) {
  return OnlineStorageService(
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.storage),
  );
}

@riverpod
LoggingService loggingService(Ref ref) {
  return LoggingService();
}

// --- Repo Providers ---

@riverpod
AppRepo appRepo(Ref ref) {
  return AppRepo(
    firestoreService: ref.watch(firestoreServiceProvider),
    notificationService: ref.watch(notificationServiceProvider),
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.general),
  );
}

@riverpod
UserRepo userRepo(Ref ref) {
  return UserRepo(
    fireStore: ref.watch(firestoreServiceProvider),
    appRepo: ref.watch(appRepoProvider),
    localStorageService: ref.watch(localStorageServiceProvider),
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.auth),
  );
}

/// Reactive auth state — the single source of truth for "who is signed in".
/// `null` ⇒ Tamu (guest). Seeds synchronously from the repo (local storage)
/// so gates can decide at tap time, then tracks [UserRepo.userAppStream].
@riverpod
class CurrentUser extends _$CurrentUser {
  @override
  UserApp? build() {
    final repo = ref.watch(userRepoProvider);
    final sub = repo.userAppStream.listen((user) => state = user);
    ref.onDispose(sub.cancel);
    return repo.signedUserOrNull;
  }
}

@riverpod
OrderRepo orderRepo(Ref ref) {
  return OrderRepo(
    api: ref.watch(firestoreServiceProvider),
    localStorageService: ref.watch(localStorageServiceProvider),
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.firestore),
  );
}

@riverpod
ProductRepo productRepo(Ref ref) {
  return ProductRepo(
    firestore: ref.watch(firestoreServiceProvider),
    onlineStorage: ref.watch(onlineStorageServiceProvider),
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.firestore),
  );
}

@riverpod
PartnerRepo partnerRepo(Ref ref) {
  return PartnerRepo(
    ref.watch(appRepoProvider),
    ref.watch(firestoreServiceProvider),
    ref.watch(onlineStorageServiceProvider),
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.general),
  );
}

@riverpod
DriverRepo driverRepo(Ref ref) {
  return DriverRepo(
    ref.watch(firestoreServiceProvider),
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.general),
  );
}

@riverpod
VoucherRepo voucherRepo(Ref ref) {
  return VoucherRepo(fireStore: ref.watch(firestoreServiceProvider));
}

@riverpod
AddressRepo addressRepo(Ref ref) {
  return AddressRepo(fireStore: ref.watch(firestoreServiceProvider));
}

/// A user's saved addresses, keyed by [userId]. Re-fetch by invalidating.
@riverpod
Future<List<SavedAddress>> userAddresses(Ref ref, String userId) {
  return ref.watch(addressRepoProvider).listForUser(userId);
}

/// A user's saved vouchers, keyed by [userId]. Empty in prod until issuance.
@riverpod
Future<List<Voucher>> userVouchers(Ref ref, String userId) {
  return ref.watch(voucherRepoProvider).listForUser(userId);
}

@riverpod
NotificationRepo notificationRepo(Ref ref) {
  return NotificationRepo(
    api: ref.watch(firestoreServiceProvider),
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.firestore),
  );
}
