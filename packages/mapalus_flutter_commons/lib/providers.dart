import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

// --- Service Providers ---

// --- Service Providers ---

@riverpod
FirestoreService firestoreService(Ref ref) {
  return FirestoreService();
}

@riverpod
LocalStorageService localStorageService(Ref ref) {
  return LocalStorageService();
}

@riverpod
NotificationService notificationService(Ref ref) {
  return NotificationService();
}

@riverpod
OnlineStorageService onlineStorageService(Ref ref) {
  return OnlineStorageService();
}

// --- Repo Providers ---

@riverpod
AppRepo appRepo(Ref ref) {
  return AppRepo(
    firestoreService: ref.watch(firestoreServiceProvider),
    notificationService: ref.watch(notificationServiceProvider),
  );
}

@riverpod
UserRepo userRepo(Ref ref) {
  return UserRepo(
    fireStore: ref.watch(firestoreServiceProvider),
    appRepo: ref.watch(appRepoProvider),
    localStorageService: ref.watch(localStorageServiceProvider),
  );
}

@riverpod
OrderRepo orderRepo(Ref ref) {
  return OrderRepo(
    api: ref.watch(firestoreServiceProvider),
    localStorageService: ref.watch(localStorageServiceProvider),
  );
}

@riverpod
ProductRepo productRepo(Ref ref) {
  return ProductRepo(
    firestore: ref.watch(firestoreServiceProvider),
    onlineStorage: ref.watch(onlineStorageServiceProvider),
  );
}

@riverpod
PartnerRepo partnerRepo(Ref ref) {
  return PartnerRepo(
    ref.watch(appRepoProvider),
    ref.watch(firestoreServiceProvider),
    ref.watch(onlineStorageServiceProvider),
  );
}
