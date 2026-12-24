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

  /// Creates the address if it has no id yet. Marking one as Utama demotes the others (done by the
  /// database).
  Future<SavedAddress> save(SavedAddress address) async {
    final values = {
      'label': address.label,
      'address': address.address,
      'detail': address.detail,
      'is_primary': address.isPrimary,
      'lat': address.lat ?? 0,
      'lng': address.lng ?? 0,
    };
    return _fromRow(
      address.id.isEmpty
          ? await _db.insert('addresses', values)
          : await _db.update('addresses', address.id, values),
    );
  }

  Future<void> delete(String addressId) => _db.delete('addresses', addressId);

  /// The database stores a missing map point as 0,0.
  SavedAddress _fromRow(DbRow row) {
    final address = SavedAddress.fromJson(row);
    return address.lat == 0 && address.lng == 0
        ? address.copyWith(lat: null, lng: null)
        : address;
  }
}
