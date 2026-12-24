import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';

/// A consumer's saved Profil addresses.
class AddressRepo {
  const AddressRepo(this._db);

  final SupabaseService _db;

  Future<List<SavedAddress>> listForUser(String userId) async {
    final rows = await _db.select('addresses', equals: {'user_id': userId});
    return rows.map(_fromRow).toList();
  }

  /// The caller makes the id once and keeps it when trying again, so a retry cannot add it twice.
  Future<SavedAddress> add(SavedAddress address) async =>
      _fromRow(await _db.create('addresses', address.id, _editable(address)));

  /// Marking an address as Utama demotes the others (done by the database).
  Future<SavedAddress> save(SavedAddress address) async =>
      _fromRow(await _db.update('addresses', address.id, _editable(address)));

  DbRow _editable(SavedAddress address) => {
    'label': address.label,
    'address': address.address,
    'detail': address.detail,
    'is_primary': address.isPrimary,
    'lat': address.lat ?? 0,
    'lng': address.lng ?? 0,
  };

  Future<void> delete(String addressId) => _db.delete('addresses', addressId);

  /// The database stores a missing map point as 0,0.
  SavedAddress _fromRow(DbRow row) {
    final address = SavedAddress.fromJson(row);
    return address.lat == 0 && address.lng == 0
        ? address.copyWith(lat: null, lng: null)
        : address;
  }
}
