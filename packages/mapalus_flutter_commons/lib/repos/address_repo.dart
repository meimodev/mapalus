import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:uuid/uuid.dart';

/// CRUD over a consumer's saved Profil addresses
/// (`users/{userId}/addresses/{id}`). Shape mirrors [VoucherRepo].
class AddressRepo {
  final FirestoreService _fireStore;

  const AddressRepo({required FirestoreService fireStore})
    : _fireStore = fireStore;

  Future<List<SavedAddress>> listForUser(String userId) async {
    final res = await _fireStore.getUserAddresses(userId);
    return res.map(SavedAddress.fromJson).toList();
  }

  /// Creates or updates an address. When [address.isPrimary] is set, demotes
  /// every other address so exactly one Utama remains.
  Future<SavedAddress> save(String userId, SavedAddress address) async {
    final id = address.id.isEmpty ? const Uuid().v4() : address.id;
    final toSave = address.copyWith(id: id);

    if (toSave.isPrimary) {
      final existing = await listForUser(userId);
      for (final other in existing) {
        if (other.id != id && other.isPrimary) {
          await _fireStore.setUserAddress(
            userId,
            other.id,
            other.copyWith(isPrimary: false).toJson(),
          );
        }
      }
    }

    await _fireStore.setUserAddress(userId, id, toSave.toJson());
    return toSave;
  }

  Future<bool> delete(String userId, String addressId) {
    return _fireStore.deleteUserAddress(userId, addressId);
  }
}
