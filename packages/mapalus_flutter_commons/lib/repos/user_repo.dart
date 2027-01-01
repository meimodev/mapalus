import 'dart:async';

import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/repos/auth_repo.dart';
import 'package:mapalus_flutter_commons/repos/balance_repo.dart';
import 'package:mapalus_flutter_commons/repos/driver_repo.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

enum SessionStatus {
  /// Signed in at Firebase; the profile is still being fetched.
  loading,
  guest,

  /// Signed in, but has no profile yet.
  register,
  signedIn,

  /// The profile could not be read; see [Session.error] and [UserRepo.reload].
  failed,
}

class Session {
  const Session(this.status, {this.user, this.account, this.error});

  final SessionStatus status;

  /// Also set while loading or failed if this person was signed in on this phone before.
  final UserApp? user;
  final AuthAccount? account;
  final AppException? error;
}

/// Who is using the app: turns the Firebase login into a Mapalus profile.
class UserRepo {
  UserRepo(
    this._db,
    this._auth,
    this._local,
    this._storage, {
    required ScopedLogger logger,
  }) : _log = logger {
    _authSub = _auth.accountChanges.listen((_) => reload());
  }

  final SupabaseService _db;
  final AuthRepo _auth;
  final LocalStorageService _local;
  final OnlineStorageService _storage;
  final ScopedLogger _log;

  late final StreamSubscription<AuthAccount?> _authSub;
  final _sessions = StreamController<Session>.broadcast();

  late Session _session = Session(
    SessionStatus.loading,
    user: _local.readUser(),
  );

  /// Goes up whenever the login may have changed, so a slow answer for an earlier one is dropped.
  var _round = 0;

  Timer? _retry;

  void dispose() {
    _retry?.cancel();
    _authSub.cancel();
    _sessions.close();
  }

  Session get session => _session;
  Stream<Session> get sessionStream => _sessions.stream;

  /// Synchronous snapshot for gates that must decide at tap time. `null` ⇒ Tamu (guest).
  UserApp? get signedUserOrNull => _session.user;
  Stream<UserApp?> get userAppStream =>
      sessionStream.map((session) => session.user).distinct();

  /// Reads the profile again. Runs by itself on sign-in and sign-out; call it after a second login was
  /// linked, or to retry when the session [SessionStatus.failed]. Without a connection it tries again
  /// by itself, because someone already known here sees no error to act on.
  Future<void> reload() async {
    _retry?.cancel();
    final round = ++_round;
    final account = _auth.account;
    if (account == null) {
      await _local.deleteUser();
      if (round == _round) _emit(const Session(SessionStatus.guest));
      return;
    }

    final known = _session.user ?? _local.readUser();
    final cached = known?.id == account.uid ? known : null;
    _emit(Session(SessionStatus.loading, user: cached, account: account));
    try {
      await _auth.openDatabaseAccess();
      // Also hands over a shop the admin prepared for this phone or email (ADR-0009).
      final rows = await _db.rpc('claim_profile') as List;
      if (round != _round) return;
      if (rows.isNotEmpty) {
        final user = UserApp.fromJson(rows.first as DbRow);
        if (account.phone.isNotEmpty && account.phone != user.phone) {
          // Changed on another phone or in the other app, which this login does not know yet.
          await _auth.refreshAccount().onError<AppException>((_, _) {});
          if (round != _round) return;
        }
        _signedIn(user);
      } else {
        await _local.deleteUser();
        _emit(Session(SessionStatus.register, account: account));
      }
    } catch (e, st) {
      _log.error('reload', error: e, stackTrace: st);
      if (round != _round) return;
      final error = e is AppException
          ? e
          : AppException('unknown', detail: '$e');
      if (const {'network', 'network-request-failed'}.contains(error.code)) {
        _retry = Timer(const Duration(seconds: 15), reload);
      }
      _emit(
        Session(
          SessionStatus.failed,
          user: cached,
          account: account,
          error: error,
        ),
      );
    }
  }

  void _signedIn(UserApp user) {
    _local.saveUser(user);
    _emit(Session(SessionStatus.signedIn, user: user, account: _auth.account));
  }

  void _emit(Session session) {
    _session = session;
    if (!_sessions.isClosed) _sessions.add(session);
  }

  /// A verified phone comes from the login. A Google login has none; [phone] is the number of the SIM
  /// that they confirmed, if any.
  Future<UserApp> register({required String name, String phone = ''}) async {
    final row = await _db.rpc('register_profile', {
      'p_name': name,
      'p_phone': phone,
    });
    final user = UserApp.fromJson(row as DbRow);
    _signedIn(user);
    return user;
  }

  Future<void> _saving = Future.value();

  /// Saves a profil edit and tells the whole app about it. Only what [edit] changes is written, one
  /// edit after the other, so quick edits or an old copy in the other app do not undo each other.
  Future<void> updateProfile(UserApp Function(UserApp user) edit) {
    final save = _saving.then((_) => _saveProfile(edit));
    _saving = save.onError((_, _) {});
    return save;
  }

  Future<void> _saveProfile(UserApp Function(UserApp user) edit) async {
    final user = _session.user;
    if (user == null) throw const AppException('not_signed_in');
    final before = user.toJson();
    final after = edit(user).toJson();
    final changes = {
      for (final column in const [
        'name',
        'email',
        'profile_image',
        'notify_orders',
        'notify_promo',
        'preferred_payment_method',
      ])
        if (after[column] != before[column]) column: after[column],
    };
    if (changes.isEmpty) return;
    final saved = UserApp.fromJson(
      await _db.update('profiles', user.id, changes),
    );
    // They may have signed out meanwhile.
    if (_session.user?.id == user.id) _signedIn(saved);
  }

  /// Admin: who can sign in to this shop.
  Future<List<UserApp>> readShopLogins(String partnerId) async {
    final rows = await _db.select(
      'profiles',
      equals: {'partner_id': partnerId},
    );
    return rows.map(UserApp.fromJson).toList();
  }

  /// Admin: moves the login of a courier or shop that lost its number to [phone] (`+62…`), and signs out
  /// all their phones. Nothing here checks who asks: the admin must.
  Future<void> changeLoginPhone(String userId, String phone) =>
      _db.invoke('change-phone', {'user_id': userId, 'phone': phone});

  /// For the admin console, which must turn everyone else away.
  Future<bool> isAdmin() async => await _db.rpc('is_admin') as bool;

  Future<void> signOut() => _auth.signOut();

  /// Hapus akun. Throws `login_again` unless the user signed in within the last minutes, and
  /// `active_order` while an order is running. If only the login is left at the end, signs out and
  /// throws `login_not_removed`.
  Future<void> deleteAccount() async {
    await _auth.requireRecentLogin();
    final id = _auth.account?.uid;
    if (_session.user?.partnerId case final shop?) {
      // Before, as nobody can reach it once they have left the shop. One that belongs to a request stays.
      await BalanceRepo.removeProof(_storage, (
        driverId: null,
        partnerId: shop,
      ));
    }
    await _db.rpc('delete_my_account');
    try {
      // After the step that may refuse, so a refusal does not delete the ID photos of a kurir who stays.
      if (id != null) {
        await DriverRepo.removeIdPhotos(_storage, id);
        await BalanceRepo.removeProof(_storage, (
          driverId: id,
          partnerId: null,
        ));
      }
      await _auth.deleteAccount();
    } on AppException {
      await signOut();
      throw const AppException('login_not_removed');
    }
  }
}
