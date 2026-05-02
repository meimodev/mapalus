import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

// --- Service Providers ---

@riverpod
FirestoreService firestoreService(FirestoreServiceRef ref) {
  return FirestoreService();
}

@riverpod
LocalStorageService localStorageService(LocalStorageServiceRef ref) {
  return LocalStorageService();
}

@riverpod
NotificationService notificationService(NotificationServiceRef ref) {
  return NotificationService();
}

@riverpod
OnlineStorageService onlineStorageService(OnlineStorageServiceRef ref) {
  return OnlineStorageService.instance;
}

// --- Repo Providers ---

@riverpod
AppRepo appRepo(AppRepoRef ref) {
  return AppRepo(
    firestoreService: ref.watch(firestoreServiceProvider),
    notificationService: ref.watch(notificationServiceProvider),
  );
}

@riverpod
UserRepo userRepo(UserRepoRef ref) {
  return UserRepo(
    appRepo: ref.watch(appRepoProvider),
    localStorageService: ref.watch(localStorageServiceProvider),
  );
}

@riverpod
OrderRepo orderRepo(OrderRepoRef ref) {
  return OrderRepo();
}

@riverpod
ProductRepo productRepo(ProductRepoRef ref) {
  return ProductRepo();
}

@riverpod
PartnerRepo partnerRepo(PartnerRepoRef ref) {
  return PartnerRepo(
    ref.watch(appRepoProvider),
    ref.watch(firestoreServiceProvider),
  );
}
