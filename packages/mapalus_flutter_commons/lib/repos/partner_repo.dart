import 'dart:io';

import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';

class PartnerRepo {
  PartnerRepo(this._db, this._storage);

  final SupabaseService _db;
  final OnlineStorageService _storage;

  Partner? _partner;

  String? get currentPartnerId => _partner?.id;

  Future<Partner?> getCurrentPartner() async => _partner;

  Future<Partner?> setCurrentPartner(String partnerId) async =>
      _partner = await fetchPartner(partnerId);

  Future<Partner?> fetchPartner(String partnerId) async {
    final row = await _db.selectById('partners', partnerId);
    return row == null ? null : Partner.fromJson(row);
  }

  Stream<Partner?> watchPartner(String partnerId) => _db.watch(
    'partners',
    () => fetchPartner(partnerId),
    where: ('id', partnerId),
  );

  /// Shops that are switched on. Some may be closed now: see [XPartner.isOpenAt].
  Future<List<Partner>> readPartnersForHome() => _partners({'is_active': true});

  /// Admin: every partner, switched off ones too.
  Stream<List<Partner>> watchPartners() =>
      _db.watch('partners', () => _partners({}));

  /// Admin: the first [limit] partners by name, switched off ones too.
  Stream<List<Partner>> watchPartnersByName({
    String search = '',
    required int limit,
  }) => _db.watch('partners', () async {
    final rows = await _db.select(
      'partners',
      nameOrPhone: search,
      orderBy: 'name',
      ascending: true,
      limit: limit,
    );
    return rows.map(Partner.fromJson).toList();
  });

  Future<List<Partner>> _partners(Map<String, Object?> equals) async {
    final rows = await _db.select('partners', equals: equals);
    return rows.map(Partner.fromJson).toList();
  }

  /// Admin: creates the shop and invites whoever signs in with this verified phone (`+62…`) or email
  /// to run it (ADR-0009). At least one of the two is needed.
  Future<Partner> createPartner(
    Partner partner, {
    String? merchantPhone,
    String? merchantEmail,
  }) async {
    final row = await _db.rpc('provision_partner', {
      'p_name': partner.name,
      'p_phone': merchantPhone,
      'p_email': merchantEmail,
      'p_category': partner.category,
      'p_open_hour': partner.openHour,
      'p_close_hour': partner.closeHour,
      'p_description': partner.description,
    });
    return Partner.fromJson(row as Map<String, dynamic>);
  }

  /// Admin: a switched-off shop is hidden and takes no orders.
  Future<Partner> setActive(String partnerId, bool active) async {
    final row = await _db.rpc('set_partner_active', {
      'p_id': partnerId,
      'p_active': active,
    });
    return Partner.fromJson(row as Map<String, dynamic>);
  }

  /// Saves only the hours, so a screen that shows the rest of the shop cannot put old ones back.
  Future<Partner> setHours(Partner partner) async => Partner.fromJson(
    await _db.update('partners', partner.id, {
      'open_hour': partner.openHour,
      'close_hour': partner.closeHour,
      'day_hours': partner.toJson()['day_hours'],
    }),
  );

  /// The shop closes or opens now, whatever its hours say, until it next opens by its hours.
  Future<Partner> setOpen(bool open) async {
    final row = await _db.rpc('set_shop_open', {'p_open': open});
    return Partner.fromJson(row as Map<String, dynamic>);
  }

  /// Saves what the shop or an admin may edit, except the days of the week and the switches: see
  /// [setHours], [setActive] and [setOpen].
  Future<Partner> updatePartner(UpdatePartnerRequest req) async {
    final partner = req.partner;
    final updated = Partner.fromJson(
      await _db.update('partners', partner.id, {
        'name': partner.name,
        'image': partner.image,
        'open_hour': partner.openHour,
        'close_hour': partner.closeHour,
        'location': partner.location?.toJson(),
        'description': partner.description,
        'phone': partner.phone,
        'category': partner.category,
      }),
    );
    if (_partner?.id == updated.id) _partner = updated;
    return updated;
  }

  /// Returns the URL to save as [Partner.image].
  Future<String> uploadImage(File image, String partnerId) =>
      _storage.uploadImage(
        image,
        bucket: 'partners',
        partnerId: partnerId,
        name: 'logo',
      );

  Future<bool> deleteImage(String partnerId) => _storage.deleteImage(
    bucket: 'partners',
    partnerId: partnerId,
    name: 'logo',
  );
}
