import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'partner_auth_notifier.g.dart';

enum PartnerAuthStatus { loading, authenticated, unauthenticated }

/// Manages the global authentication state for the partner app.
///
/// Responsibilities:
/// - On startup: restores session from Firebase Auth + Hive cache (or re-fetches
///   from Firestore when the cache is stale), then sets the status accordingly.
/// - Listens to [FirebaseAuth.authStateChanges]: when Firebase revokes the token
///   it clears both UserApp and Partner from the local cache automatically.
/// - Exposes [setAuthenticated] so [SigningController] can signal a completed
///   sign-in without duplicating the Firestore calls.
/// - Exposes [signOut] for the Settings screen.
@riverpod
class PartnerAuthNotifier extends _$PartnerAuthNotifier {
  @override
  PartnerAuthStatus build() {
    // Listen for Firebase token revocation so we can react immediately.
    final sub = FirebaseAuth.instance.authStateChanges().listen(
      _onFirebaseAuthChange,
    );
    ref.onDispose(sub.cancel);

    // Kick off the startup check asynchronously.
    _checkAuthOnStartup();

    return PartnerAuthStatus.loading;
  }

  // ── Public API ──────────────────────────────────────────────────────────────

  /// Called by [SigningController] after a successful OTP + partner lookup.
  void setAuthenticated() => state = PartnerAuthStatus.authenticated;

  /// Called by Settings → sign-out button.
  Future<void> signOut() async {
    final userRepo = ref.read(userRepoProvider);
    await userRepo.signOut();
    await ref.read(localStorageServiceProvider).deletePartner();
    state = PartnerAuthStatus.unauthenticated;
  }

  // ── Internal ────────────────────────────────────────────────────────────────

  void _onFirebaseAuthChange(User? user) {
    // Only react to sign-out events; sign-in is handled by SigningController.
    if (user == null && state != PartnerAuthStatus.loading) {
      ref.read(localStorageServiceProvider).deletePartner();
      state = PartnerAuthStatus.unauthenticated;
    }
  }

  Future<void> _checkAuthOnStartup() async {
    // Yield to the event loop so build() can finish returning the initial loading state.
    // Otherwise, modifying state synchronously inside build() throws an exception.
    await Future.microtask(() {});

    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      state = PartnerAuthStatus.unauthenticated;
      return;
    }

    final localStorage = ref.read(localStorageServiceProvider);

    // Fast path: both objects are in cache.
    final cachedUser = localStorage.readUser();
    final cachedPartner = localStorage.readPartner();
    if (cachedUser != null && cachedPartner != null) {
      // Warm up the in-memory partner reference so the rest of the app can
      // call partnerRepo.getCurrentPartner() without hitting Firestore.
      await ref.read(partnerRepoProvider).setCurrentPartner(cachedPartner.id);
      state = PartnerAuthStatus.authenticated;
      return;
    }

    // Slow path: Firebase auth is still valid but the cache is missing.
    // This happens after a fresh install with a live token or a cache wipe.
    await _fetchAndCacheFromFirestore(firebaseUser);
  }

  Future<void> _fetchAndCacheFromFirestore(User firebaseUser) async {
    final phone = firebaseUser.phoneNumber;
    if (phone == null) {
      await _signOutAndClear();
      return;
    }

    final userRepo = ref.read(userRepoProvider);
    final userApp = await userRepo.getUser(GetUserRequest(phone: phone));

    if (userApp == null) {
      await _signOutAndClear();
      return;
    }

    final partnerId = userApp.partnerId;
    if (partnerId == null || partnerId.isEmpty) {
      await _signOutAndClear();
      return;
    }

    final partnerRepo = ref.read(partnerRepoProvider);
    final partner = await partnerRepo.setCurrentPartner(partnerId);
    if (partner == null) {
      await _signOutAndClear();
      return;
    }

    final localStorage = ref.read(localStorageServiceProvider);
    localStorage.saveUser(userApp);
    localStorage.savePartner(partner);

    state = PartnerAuthStatus.authenticated;
  }

  Future<void> _signOutAndClear() async {
    final userRepo = ref.read(userRepoProvider);
    await userRepo.signOut();
    await ref.read(localStorageServiceProvider).deletePartner();
    state = PartnerAuthStatus.unauthenticated;
  }
}
