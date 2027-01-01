import 'dart:io';
import 'dart:typed_data';

import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

/// What a kurir sends so an admin can check who they are. The name is the file's name.
enum IdPhoto {
  ktp('KTP'),
  selfie('Selfie dengan KTP');

  const IdPhoto(this.label);
  final String label;
}

/// Data access for the kurir (delivery driver) identity. See CONTEXT.md
/// "Pengantaran lewat kurir". A driver's id is the user's own id.
class DriverRepo {
  DriverRepo(this._db, this._storage);

  final SupabaseService _db;
  final OnlineStorageService _storage;

  static const _idBucket = 'courier-ids';
  static String _idPath(String id, IdPhoto photo) => '$id/${photo.name}.jpg';

  /// For when the account is deleted, or see [deleteIdPhotos] (ADR-0018).
  static Future<void> removeIdPhotos(OnlineStorageService storage, String id) =>
      storage.remove(_idBucket, [
        for (final photo in IdPhoto.values) _idPath(id, photo),
      ]);

  /// Admin: when the kurir asks for it. They stay registered.
  Future<void> deleteIdPhotos(String id) => removeIdPhotos(_storage, id);

  /// Admin: null if there is none.
  Future<Uint8List?> idPhoto(String id, IdPhoto photo) =>
      _storage.download(_idBucket, _idPath(id, photo));

  Future<Driver?> getDriver(String id) async {
    final row = await _db.selectById('drivers', id);
    return row == null ? null : Driver.fromJson(row);
  }

  Stream<Driver?> watchDriver(String id) =>
      _db.watch('drivers', () => getDriver(id), where: ('id', id));

  /// Admin: stream drivers, optionally filtered by vetting status.
  Stream<List<Driver>> watchDrivers({DriverStatus? status}) =>
      _db.watch('drivers', () async {
        final rows = await _db.select(
          'drivers',
          equals: {'status': ?status?.name.toUpperCase()},
        );
        return rows.map(Driver.fromJson).toList();
      });

  /// Admin: the first [limit] drivers with a decision, by name or with the [latest] decision first.
  Stream<List<Driver>> watchDecided({
    String search = '',
    bool latest = false,
    required int limit,
  }) => _db.watch('drivers', () async {
    final rows = await _db.select(
      'drivers',
      oneOf: {
        'status': [
          for (final status in [DriverStatus.approved, DriverStatus.suspended])
            status.name.toUpperCase(),
        ],
      },
      nameOrPhone: search,
      orderBy: latest ? 'decided_at' : 'name',
      ascending: !latest,
      limit: limit,
    );
    return rows.map(Driver.fromJson).toList();
  });

  /// Self-serve registration. The database always starts a driver as `pending`; approval is an admin
  /// act (see [setStatus]). The kurir cannot edit it afterwards, because the admin checked
  /// these details; an admin can, see [updateDetails].
  Future<Driver> register(Driver driver, Map<IdPhoto, File> photos) async {
    // First, so that nobody is in the admin's queue without them. If the insert then fails, a
    // retry replaces them.
    await Future.wait([
      for (final MapEntry(:key, :value) in photos.entries)
        _storage.uploadPrivate(value, _idBucket, _idPath(driver.id, key)),
    ]);
    return Driver.fromJson(
      await _db.insert('drivers', {
        'id': driver.id,
        'name': driver.name,
        'phone': driver.phone,
        'image': driver.image,
        'vehicle': driver.vehicle,
        'plate': driver.plate,
        ..._account(driver),
      }),
    );
  }

  static Map<String, String> _account(Driver driver) => {
    'bank': driver.bank,
    'account_number': driver.accountNumber,
    'account_owner': driver.accountOwner,
  };

  /// Admin: puts the name, vehicle, plate and bank account right, and says who is Mapalus' own. Orders already claimed
  /// keep the old ones. The phone is their login: see [UserRepo.changeLoginPhone].
  Future<Driver> updateDetails(Driver driver) async => Driver.fromJson(
    await _db.update('drivers', driver.id, {
      'name': driver.name,
      'vehicle': driver.vehicle,
      'plate': driver.plate,
      'is_backup': driver.isBackup,
      ..._account(driver),
    }),
  );

  /// Siap terima pesanan: see [Driver.onDuty]. For an approved kurir.
  Future<Driver> setOnDuty(bool on) async {
    final row = await _db.rpc('set_on_duty', {'p_on': on});
    return Driver.fromJson(row as Map<String, dynamic>);
  }

  /// Where this kurir is. The database keeps only the last place, and only while they are on duty.
  Future<void> setPosition(double latitude, double longitude) => _db.rpc(
    'set_position',
    {'p_latitude': latitude, 'p_longitude': longitude},
  );

  /// Admin verification decision: approved or suspended. The database records who decided and when.
  /// See ADR-0008.
  Future<Driver> setStatus(String driverId, DriverStatus status) async {
    final row = await _db.rpc('set_driver_status', {
      'p_id': driverId,
      'p_status': status.name.toUpperCase(),
    });
    return Driver.fromJson(row as Map<String, dynamic>);
  }
}
