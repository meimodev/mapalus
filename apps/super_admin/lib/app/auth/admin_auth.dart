import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Email/password auth for the console. Per ADR-0007: any account that can sign
/// in is an admin — there is no roles collection or custom claim. Admins are
/// provisioned by hand in the Firebase Console.
final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

/// The signed-in admin (or null). Drives the router's auth redirect.
final adminAuthStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(firebaseAuthProvider).authStateChanges(),
);

final adminAuthProvider = Provider<AdminAuth>(
  (ref) => AdminAuth(ref.watch(firebaseAuthProvider)),
);

class AdminAuth {
  AdminAuth(this._auth);
  final FirebaseAuth _auth;

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> signOut() => _auth.signOut();
}
