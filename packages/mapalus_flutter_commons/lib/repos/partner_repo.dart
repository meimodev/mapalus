import 'dart:io';

import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/services/services.dart';

class PartnerRepo {
  final FirestoreService _firestore;

  final AppRepo _appRepo;
  final OnlineStorageService _storage;
  final ScopedLogger _log;

  Partner? _partner;

  PartnerRepo(
    this._appRepo,
    this._firestore,
    this._storage, {
    required ScopedLogger logger,
  }) : _log = logger;

  String? get currentPartnerId => _partner?.id;

  Future<Partner?> getCurrentPartner() async {
    if (_partner == null) {
      _log.warning(
        'getCurrentPartner',
        'Partner not logged in, call setCurrentPartnerFirst()',
      );
    }
    return _partner;
  }

  Stream<Partner?> watchPartner(String partnerId) {
    return _firestore.exposePartner(partnerId).map((data) {
      if (data == null) return null;
      return Partner.fromJson(data);
    });
  }

  Future<Partner?> setCurrentPartner(String partnerId) async {
    final partner = await getPartners(GetPartnerRequest(partnerId: partnerId));
    _partner = partner;
    return partner;
  }

  Future<Partner?> fetchPartner(String partnerId) async {
    _log.info('fetchPartner', partnerId);
    final data = await _firestore.getPartnerKey(partnerId);
    if (data == null) return null;
    return Partner.fromJson(data);
  }

  Future<Partner?> getPartners(GetPartnerRequest req) async {
    final res = await _firestore.getPartners(req);
    if (res.isEmpty) {
      return null;
    }
    return Partner.fromJson(res.first);
  }

  Future<Partner> updatePartner(UpdatePartnerRequest req) async {
    _log.info('updatePartner', req.partner.id);
    final res = await _firestore.updatePartner(req);
    if (res == null) return req.partner;
    final updated = Partner.fromJson(res);
    _partner = updated;
    return updated;
  }

  Future<Partner> updatePartnerMetaData(Partner partner) async {
    final String updatedFcmToken = await _appRepo.getPushNotificationToken();

    return await updatePartner(
      UpdatePartnerRequest(
        partner: partner.copyWith(
          lastActiveTimeStamp: DateTime.now(),
          fcmToken: updatedFcmToken,
        ),
      ),
    );
  }

  Future<String?> uploadImage(File image, String partnerId) async {
    return await _storage.uploadImage(image, "partners", partnerId);
  }

  Future<bool> deleteImage(String partnerId) async {
    return await _storage.deleteImage("partners", partnerId);
  }

  Future<DeliveryModifiers?> getDeliveryModifiers() async {
    final result = await _firestore.readDeliveryModifiers();
    if (result == null) return null;
    return DeliveryModifiers.fromJson(result);
  }

  Future<void> setDeliveryModifiers(DeliveryModifiers data) async {
    await _firestore.createDeliveryModifiers(data.toJson());
  }

  Future<UsersInfo?> getUsersInfo() async {
    final result = await _firestore.getUsersInfo();
    if (result == null) return null;
    return UsersInfo.fromMap(result);
  }

  Future<UsersInfo?> queryUsersInfo(String dateTimeString) async {
    final result = await _firestore.queryUsersInfo(dateTimeString);
    if (result == null) return null;
    return UsersInfo.fromMap(result);
  }

  Future<List<Partner>> readPartnersForHome() async {
    final result = await _firestore.getPartners(const GetPartnerRequest());
    return result.map(Partner.fromJson).toList();
  }
}
