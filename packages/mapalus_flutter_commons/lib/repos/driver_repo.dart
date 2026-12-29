import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

/// Data access for the kurir (delivery driver) identity. See CONTEXT.md
/// "Pengantaran lewat kurir". A driver's id is the user's own id.
class DriverRepo {
  DriverRepo(this._db);

  final SupabaseService _db;

  Future<Driver?> getDriver(String id) async {
    final row = await _db.selectById('drivers', id);
    return row == null ? null : Driver.fromJson(row);
  }

  Stream<Driver?> watchDriver(String id) =>
      _db.watch('drivers', () => getDriver(id), where: ('id', id));

  /// Admin: stream drivers, optionally filtered by vetting status.
  Stream<List<Driver>> watchDrivers({DriverStatus? status}) =>
      _db.watch('drivers', () async {
        final rows = await _db.select('drivers');
        return rows
            .map(Driver.fromJson)
            .where((d) => status == null || d.status == status)
            .toList();
      });

  /// Self-serve registration. The database always starts a driver as `pending`; approval is an admin
  /// act (see [setStatus]). Not editable afterwards, because the admin checked these details.
  Future<Driver> register(Driver driver) async => Driver.fromJson(
    await _db.insert('drivers', {
      'id': driver.id,
      'name': driver.name,
      'phone': driver.phone,
      'image': driver.image,
      'vehicle': driver.vehicle,
      'plate': driver.plate,
    }),
  );

  /// Siap terima pesanan: see [Driver.onDuty]. For an approved kurir.
  Future<Driver> setOnDuty(bool on) async {
    final row = await _db.rpc('set_on_duty', {'p_on': on});
    return Driver.fromJson(row as Map<String, dynamic>);
  }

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
