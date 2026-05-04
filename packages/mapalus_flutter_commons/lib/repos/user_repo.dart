import 'dart:async';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:uuid/uuid.dart';

class UserRepo {
  final FirestoreService _fireStore;
  final _auth = FirebaseAuth.instance;

  final AppRepo _appRepo;
  final LocalStorageService _localStorageService;
  final ScopedLogger _log;

  UserApp? _signedUser;
  int? _resendToken;
  String? _verificationId;
  User? _firebaseUser;

  void Function(UserApp value)? onSuccessSigning;
  void Function(String value)? onUnregisteredUser;
  void Function()? onSigningOut;

  final _debounce = Debounce(const Duration(milliseconds: 500));

  final _userAppStream = StreamController<UserApp?>.broadcast();

  void dispose() {
    _userAppStream.close();
  }

  UserRepo({
    required FirestoreService fireStore,
    required AppRepo appRepo,
    required LocalStorageService localStorageService,
    required ScopedLogger logger,
  }) : _fireStore = fireStore,
       _localStorageService = localStorageService,
       _log = logger,
       _appRepo = appRepo {
    _auth.authStateChanges().listen((user) async {
      _onAuthStateChanges(user, "authStateChanges()");
    });
    _auth.idTokenChanges().listen((user) async {
      _onAuthStateChanges(user, "idTokenChanges()");
    });
  }

  void _onAuthStateChanges(User? user, String source) async {
    _debounce.call(() async {
      if (user == null) {
        _log.info('$source user = null');
        _signedUser = null;
        return;
      }

      _firebaseUser = user;

      _log.info('$source Phone number confirmed ${user.phoneNumber}');

      final UserApp? resultUser = await getUser(
        GetUserRequest(phone: user.phoneNumber!),
      );

      if (resultUser != null) {
        _log.info('$source signed success $resultUser');
        await _signing(resultUser);
        return;
      }
      // user is not registered

      if (onUnregisteredUser != null) {
        _debounce.call(() {
          onUnregisteredUser!(user.phoneNumber!);
        });
      }
      _signedUser = null;
      // _shouldCallIdChange = true;
      _log.info('$source Phone is not registered ${user.phoneNumber!}');
    });
  }

  Future<void> _signing(UserApp user) async {
    // final updatedUser = await updateUserMetaData(user);
    _localStorageService.saveUser(user);
    _signedUser = user;

    _debounce.call(() {
      _userAppStream.add(user);
    });

    if (onSuccessSigning != null) {
      _debounce.call(() {
        onSuccessSigning!(user);
        onSuccessSigning = null;
      });
    }
  }

  Future<UserApp> updateUserMetaData(UserApp user) async {
    final String updatedUserDeviceInfo = await _appRepo.getUserDeviceInfo();
    final String updatedFcmToken = await _appRepo.getPushNotificationToken();

    return await updateUser(
      PostUserRequest(
        user: user.copyWith(
          lastActiveTimeStamp: DateTime.now(),
          deviceInfo: updatedUserDeviceInfo,
          fcmToken: updatedFcmToken,
        ),
      ),
    );
  }

  Future<UserApp> updateUser(PostUserRequest req) async {
    final res = await _fireStore.createOrUpdateUser(req);
    if (res == null) return req.user;
    return UserApp.fromJson(res);
  }

  /// Get the current signed in User
  Future<UserApp?> getSignedUser() async {
    if (_signedUser != null) return _signedUser;

    final localUser = _localStorageService.readUser();
    if (localUser != null) {
      _log.info('getCurrentUser() retrieved from localStorage');
      return localUser;
    }

    if (_firebaseUser != null) {
      final result = await getUser(
        GetUserRequest(phone: _firebaseUser!.phoneNumber!),
      );
      if (result != null) {
        _log.info('getCurrentUser() retrieved from remote database');
        return result;
      }
    }
    _log.info('getCurrentUser() no user signed in');
    return null;
  }

  Future<UserApp> registerUser({required String name}) async {
    if (_firebaseUser == null) {
      throw Exception('verify phone first to continue registering');
    }
    final userApp = UserApp(
      name: name,
      phone: _firebaseUser!.phoneNumber!,
      uid: _firebaseUser!.uid,
      deviceInfo: await _appRepo.getUserDeviceInfo(),
      fcmToken: await _appRepo.getPushNotificationToken(),
      documentId: const Uuid().v4(),
      lastActiveTimeStamp: DateTime.now(),
      createdAt: DateTime.now(),
    );
    await _signing(userApp);
    final res = await _fireStore.createOrUpdateUser(
      PostUserRequest(user: userApp),
    );
    if (res == null) return userApp;
    return UserApp.fromJson(res);
  }

  Future<void> requestOTP(
    String phone,
    Function(Result result) onResult,
  ) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phone.phoneCleanUseCountryCode,
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _auth.signInWithCredential(credential);
          _log.info('requestOtp VERIFICATION AUTOMATICALLY RETRIEVED');
          onResult(Result(message: "PROCEED", error: false));
        },
        verificationFailed: (FirebaseAuthException e) async {
          _log.warning('requestOtp VERIFICATION FAILED', 'AUTH EXCEPTION $e');
          onResult(
            Result(
              message: "Verifikasi gagal, silahkan coba sesaat lagi",
              error: true,
            ),
          );
        },
        codeSent: (String id, int? token) {
          _verificationId = id;
          _resendToken = token;

          _log.info('requestOtp CODE SENT');
          onResult(Result(message: "SENT", error: false));
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _log.info('requestOtp AUTO RETRIEVAL FAILED, VERIFY MANUALLY');
          onResult(Result(message: "MANUAL_VERIFICATION", error: false));
        },
        forceResendingToken: _resendToken,
      );
    } catch (e, st) {
      _log.error('requestOtp UNKNOWN ERROR', error: e, stackTrace: st);
      onResult(Result(message: "UNKNOWN_ERROR", error: true));
    }
  }

  Future<void> verifyOTP(
    String smsCode,
    void Function(Result result) onResult,
  ) async {
    final PhoneAuthCredential credential = PhoneAuthProvider.credential(
      verificationId: _verificationId!,
      smsCode: smsCode,
    );

    try {
      await _auth.signInWithCredential(credential);
      _log.info('verifyOTP MANUAL SIGNING SUCCESSFUL');
      onResult(Result(message: "PROCEED", error: false));
    } on FirebaseAuthException catch (e, st) {
      _log.error('verifyOTP AuthException', error: e, stackTrace: st);

      if (e.code == "invalid-verification-code") {
        _log.info('verifyOTP INVALID CODE');

        onResult(
          Result(
            message: "Kode OTP salah, silahkan periksa & coba masukkan kembali",
            error: true,
          ),
        );
      } else if (e.code == "invalid-verification-id") {
        _log.info('verifyOTP INVALID VERIFICATION ID');

        onResult(
          Result(
            message: "Terjadi Kesalahan Silahkan Coba Kembali",
            error: true,
          ),
        );
      } else if (e.code == 'session-expired') {
        _log.info('verifyOTP SESSION EXPIRED');

        onResult(
          Result(
            message: "Kode kadaluarsa, Silahkan kembali dan nomor HP kembali",
            error: true,
          ),
        );
      } else {
        _log.info('verifyOTP UNKNOWN ERROR $e');

        onResult(
          Result(
            message:
                "Koneksi kami dengan anda sedang bermasalah, silahkan coba sesaat lagi",
            error: true,
          ),
        );
      }
    }
  }

  Future<void> signOut() async {
    _log.info('signing out...');

    await FirebaseAuth.instance.signOut();
    _signedUser = null;
    await _localStorageService.deleteUser();
    _firebaseUser = null;
    _debounce.call(() {
      _userAppStream.add(null);
    });

    if (onSigningOut != null) {
      _debounce.call(() {
        onSigningOut!();
      });
    }
  }

  Future<bool> deleteUser(String phone) async {
    if (_firebaseUser != null) {
      try {
        await _firebaseUser!.delete();
      } catch (e) {
        throw Exception('sign to confirm');
      }
    }
    return await _fireStore.deleteUser(phone);
  }

  /// Get user from database
  Future<UserApp?> getUser(GetUserRequest req) async {
    final res = await _fireStore.getUsers(req);
    if (res.isEmpty) return null;

    return UserApp.fromJson(res.first);
  }

  Stream<UserApp?> get userAppStream => _userAppStream.stream;

  void testOnSuccess(String phone) async {
    final user = await getUser(GetUserRequest(phone: phone));
    await _signing(user!);
    onSuccessSigning?.call(user);
    _userAppStream.add(user);
  }
}
