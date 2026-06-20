import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/enums.dart';

/// Typed seed helpers for integration tests. They write model documents
/// straight to the (emulator-pointed) `FirebaseFirestore.instance` using the
/// same `toJson()` the production repos use, so seeded data round-trips
/// identically. Call them in a test's arrange step, after the app's
/// `bootstrap()` has connected Firestore to the emulator. See ADR-0011.
///
/// Collection names mirror `FirestoreService`: `partners`, `drivers`, `users`,
/// `orders`.

FirebaseFirestore get _db => FirebaseFirestore.instance;

/// Seeds a [Partner]. Leave [location] null (or pass `(0,0)` coords) to model a
/// "Belum diatur" map point. Returns the written model.
Future<Partner> seedPartner({
  required String id,
  String name = 'Toko Uji',
  String openHour = '08:00',
  String closeHour = '22:00',
  Location? location,
  String phone = '',
  String category = '',
  bool isActive = true,
}) async {
  final partner = Partner(
    id: id,
    name: name,
    openHour: openHour,
    closeHour: closeHour,
    lastActiveTimeStamp: DateTime.now(),
    location: location,
    phone: phone,
    category: category,
    isActive: isActive,
  );
  await _db.collection('partners').doc(id).set(partner.toJson());
  return partner;
}

/// Seeds a [Driver] (kurir). Defaults to `pending`; pass
/// [DriverStatus.approved] for a kurir that can claim from the pool.
Future<Driver> seedDriver({
  required String id,
  String name = 'Kurir Uji',
  String phone = '',
  DriverStatus status = DriverStatus.pending,
  String decidedBy = '',
}) async {
  final driver = Driver(
    id: id,
    name: name,
    phone: phone,
    status: status,
    createdAt: DateTime.now(),
    decidedAt: status == DriverStatus.pending ? null : DateTime.now(),
    decidedBy: decidedBy,
  );
  await _db.collection('drivers').doc(id).set(driver.toJson());
  return driver;
}

/// Seeds a [UserApp] consumer/merchant phone account. Set [partnerId] to link
/// the account to a merchant (see CONTEXT.md "Mendaftarkan mitra").
Future<UserApp> seedUser({
  required String documentId,
  required String phone,
  required String uid,
  String name = 'Pengguna Uji',
  String? partnerId,
  String email = '',
}) async {
  final user = UserApp(
    documentId: documentId,
    phone: phone,
    uid: uid,
    name: name,
    partnerId: partnerId,
    email: email,
    createdAt: DateTime.now(),
    lastActiveTimeStamp: DateTime.now(),
  );
  await _db.collection('users').doc(documentId).set(user.toJson());
  return user;
}

/// Escape hatch for collections without a typed helper yet (e.g. `orders`,
/// `delivery_time`). Writes [data] to `collection/id`.
Future<void> seedRaw(
  String collection,
  String id,
  Map<String, dynamic> data,
) async {
  await _db.collection(collection).doc(id).set(data);
}
