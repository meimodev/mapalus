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
VoucherRepo voucherRepo(Ref ref) {
  return const VoucherRepo();
}

@riverpod
NotificationRepo notificationRepo(Ref ref) {
  return NotificationRepo(
    api: ref.watch(firestoreServiceProvider),
    logger: ref.watch(loggingServiceProvider).logger(LogCategory.firestore),
  );
}
