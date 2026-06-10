import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

/// Data access for the kurir (delivery driver) identity. See CONTEXT.md
/// "Pengantaran lewat kurir".
class DriverRepo {
  final FirestoreService _firestore;
  final ScopedLogger _log;

  DriverRepo(this._firestore, {required ScopedLogger logger}) : _log = logger;

  Future<Driver?> getDriver(String id) async {
    final data = await _firestore.getDriver(id);
    if (data == null) return null;
    return Driver.fromJson(data);
  }

  Stream<Driver?> watchDriver(String id) {
    return _firestore.exposeDriver(id).map((data) {
      if (data == null) return null;
      return Driver.fromJson(data);
    });
  }

  /// Admin: stream drivers, optionally filtered by vetting status.
  Stream<List<Driver>> watchDrivers({DriverStatus? status}) {
    return _firestore
        .exposeDrivers(status: status)
        .map((list) => list.map(Driver.fromJson).toList());
  }

  /// Self-serve registration — creates a `pending` Driver. Approval is an
  /// admin act (see [approve]).
  Future<Driver> register(Driver driver) async {
    final pending = driver.copyWith(status: DriverStatus.pending);
    await _firestore.setDriver(pending);
    _log.info('register', pending.id);
    return pending;
  }

  Future<void> save(Driver driver) => _firestore.setDriver(driver);

  /// Admin verification decision. Stamps who decided ([decidedBy]) and when so
  /// the console's Riwayat view can show provenance. See ADR-0008.
  Future<void> setStatus(
    Driver driver,
    DriverStatus status, {
    required String decidedBy,
  }) async {
    await _firestore.setDriver(
      driver.copyWith(
        status: status,
        decidedAt: DateTime.now(),
        decidedBy: decidedBy,
      ),
    );
    _log.info('setStatus', '${driver.id} -> ${status.name} by $decidedBy');
  }
}
