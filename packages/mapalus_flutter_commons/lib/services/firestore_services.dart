import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

class FirestoreService {
  FirebaseFirestore fireStore;
  final ScopedLogger _log;

  FirestoreService({required ScopedLogger logger})
    : fireStore = FirebaseFirestore.instance,
      _log = logger;

  final String _keyCollectionApp = 'app';
  final String _keyCollectionDeliveryTime = 'delivery_time';
  final String _keyCollectionOrders = 'orders';
  final String _keyCollectionPartners = 'partners';
  final String _keyCollectionDrivers = 'drivers';
  final String _keyCollectionProducts = 'products';
  final String _keyCollectionUsers = 'users';
  static const _keyCollectionNotifications = 'notifications';

  final String _keyDocumentDeliveryTimeEnv = 'config';

  /// Type-safe wrapper that awaits, times, and logs every Firestore operation.
  Future<T?> _run<T>(String operation, Future<T> Function() request) async {
    final sw = Stopwatch()..start();
    try {
      final result = await request();
      sw.stop();
      _log.info(operation, '${sw.elapsedMilliseconds}ms');
      return result;
    } catch (e, st) {
      sw.stop();
      _log.error(
        operation,
        detail: '${sw.elapsedMilliseconds}ms',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }

  // ── Users ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> getUser(String phone) async {
    final col = fireStore.collection(_keyCollectionUsers);
    final doc = await _run(
      'getUser',
      () => col.doc(phone.phoneCleanUseZero).get(),
    );
    return doc?.data();
  }

  Future<bool> checkPhoneRegistration(String phone) async {
    final col = fireStore.collection(_keyCollectionUsers);
    final doc = await _run(
      'checkPhoneRegistration',
      () => col.doc(phone.phoneCleanUseZero).get(),
    );
    return doc?.exists ?? false;
  }

  Future<Map<String, dynamic>?> createOrUpdateUser(PostUserRequest req) async {
    final users = fireStore.collection(_keyCollectionUsers);
    await _run(
      'createOrUpdateUser ${req.user.documentId}',
      () => users.doc(req.user.documentId).set(req.user.toJson()),
    );
    return req.user.toJson();
  }

  Future<bool> deleteUser(String id) async {
    final users = fireStore.collection(_keyCollectionUsers);
    await _run('deleteUser $id', () => users.doc(id).delete());
    return true;
  }

  Future<List<Map<String, dynamic>>> getUsers(GetUserRequest req) async {
    final users = fireStore.collection(_keyCollectionUsers);

    Query<Map<String, dynamic>> query = users;
    if (req.documentId != null) {
      query = query.where('document_id', isEqualTo: req.documentId);
    }
    if (req.phone != null) {
      query = query.where(
        'phone',
        isEqualTo: req.phone!.phoneCleanUseCountryCode,
      );
    }
    if (req.limit > 0) {
      query = query.limit(req.limit);
    }

    final res = await _run('getUsers $req', () => query.get());
    final result = res?.docs.map((e) => e.data()).toList() ?? [];
    _log.info('getUsers', 'count=${result.length}');
    return result;
  }

  // ── Saved addresses (users/{doc}/addresses) ──────────────────────────────

  Future<List<Map<String, dynamic>>> getUserAddresses(String userId) async {
    final col = fireStore
        .collection(_keyCollectionUsers)
        .doc(userId)
        .collection('addresses');
    final docs = await _run('getUserAddresses $userId', col.get);
    final result = docs?.docs.map((e) => e.data()).toList() ?? [];
    _log.info('getUserAddresses', 'count=${result.length}');
    return result;
  }

  Future<bool> setUserAddress(
    String userId,
    String addressId,
    Map<String, dynamic> data,
  ) async {
    final col = fireStore
        .collection(_keyCollectionUsers)
        .doc(userId)
        .collection('addresses');
    await _run(
      'setUserAddress $userId/$addressId',
      () => col.doc(addressId).set(data),
    );
    return true;
  }

  Future<bool> deleteUserAddress(String userId, String addressId) async {
    final col = fireStore
        .collection(_keyCollectionUsers)
        .doc(userId)
        .collection('addresses');
    await _run(
      'deleteUserAddress $userId/$addressId',
      () => col.doc(addressId).delete(),
    );
    return true;
  }

  // ── User vouchers (users/{doc}/vouchers) ──────────────────────────────────

  Future<List<Map<String, dynamic>>> getUserVouchers(String userId) async {
    final col = fireStore
        .collection(_keyCollectionUsers)
        .doc(userId)
        .collection('vouchers');
    final docs = await _run('getUserVouchers $userId', col.get);
    final result = docs?.docs.map((e) => e.data()).toList() ?? [];
    _log.info('getUserVouchers', 'count=${result.length}');
    return result;
  }

  // ── App / Config ──────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> getDeliveryTimes() async {
    final col = fireStore.collection(_keyCollectionDeliveryTime);
    final doc = await _run(
      'getDeliveryTimes',
      () => col
          .doc(_keyDocumentDeliveryTimeEnv)
          .get(const GetOptions(source: Source.server)),
    );
    return doc?.data();
  }

  /// Admin: write the delivery-slot config doc (`delivery_time/config`).
  /// Merges so partial updates (e.g. one slot's `enabled`) don't clobber the
  /// rest of the document.
  Future<void> setDeliveryTimes(Map<String, dynamic> data) async {
    final col = fireStore.collection(_keyCollectionDeliveryTime);
    await _run(
      'setDeliveryTimes',
      () => col
          .doc(_keyDocumentDeliveryTimeEnv)
          .set(data, SetOptions(merge: true)),
    );
  }

  Future<Map<String, dynamic>?> getAppVersion({bool isMapalus = true}) async {
    final app = fireStore.collection(_keyCollectionApp);
    final doc = await _run(
      'getAppVersion isMapalus=$isMapalus',
      () => app.doc(isMapalus ? 'mapalus' : 'mapalus_partner').get(),
    );
    return doc?.data();
  }

  Future<Map<String, dynamic>?> getAppKeys() async {
    final app = fireStore.collection(_keyCollectionApp);
    final doc = await _run('getAppKeys', () => app.doc('keys').get());
    return doc?.data();
  }

  Future<Map<String, dynamic>?> getDeliveryModifiers() async {
    final app = fireStore.collection(_keyCollectionApp);
    final doc = await _run(
      'getDeliveryModifiers',
      () => app.doc('delivery_fee').get(),
    );
    return doc?.data();
  }

  Future<Map<String, dynamic>?> readDeliveryModifiers() async {
    final app = fireStore.collection(_keyCollectionApp);
    final doc = await _run(
      'readDeliveryModifiers',
      () => app.doc('delivery_fee').get(),
    );
    return doc?.data();
  }

  Future<bool> createDeliveryModifiers(Map<String, dynamic> data) async {
    final app = fireStore.collection(_keyCollectionApp);
    await _run(
      'createDeliveryModifiers',
      () => app.doc('delivery_fee').set(data),
    );
    return true;
  }

  Future<Map<String, dynamic>?> getUsersInfo() async {
    final app = fireStore.collection(_keyCollectionApp);
    final doc = await _run('getUsersInfo', () => app.doc('users_info').get());
    return doc?.data();
  }

  Future<Map<String, dynamic>?> queryUsersInfo(String dateTimeString) async {
    // TODO: re-implement user info aggregation when needed
    return null;
  }

  Future<Map<String, dynamic>?> getAppAnnouncement() async {
    final app = fireStore.collection(_keyCollectionApp);
    final doc = await _run(
      'getAppAnnouncement',
      () => app.doc('announcement').get(),
    );
    return doc?.data();
  }

  Future<List<String>> getProductCategories() async {
    final apps = fireStore.collection(_keyCollectionApp);
    final doc = await _run(
      'getProductCategories',
      () => apps.doc('categories').get(),
    );

    final res = doc?.data();
    if (res == null) return [];

    final List<dynamic> data = res['data'];
    return data.map((e) => e.toString()).toList();
  }

  // ── Orders ────────────────────────────────────────────────────────────

  Future<bool> createOrUpdateOrder(PostOrderRequest req) async {
    final orders = fireStore.collection(_keyCollectionOrders);
    await _run(
      'createOrUpdateOrder ${req.order.id}',
      () => orders.doc(req.order.id).set(req.order.toJson()),
    );
    return true;
  }

  Future<Map<String, dynamic>?> readOrder(String id) async {
    final col = fireStore.collection(_keyCollectionOrders);
    final doc = await _run('readOrder $id', () => col.doc(id).get());
    return doc?.data();
  }

  Future<List<Map<String, dynamic>>> readUserOrders(String userPhone) async {
    final col = fireStore.collection(_keyCollectionOrders);
    final docs = await _run(
      'readUserOrders',
      () => col
          .where('order_by.phone', isEqualTo: userPhone.phoneCleanUseZero)
          .get(),
    );
    if (docs == null) return [];

    final res = docs.docs.map((e) => e.data()).toList();
    _log.info('readUserOrders', 'count=${res.length}');
    return res;
  }

  Future<Map<String, dynamic>?> updateOrder(
    String orderId,
    Map<String, dynamic> data,
  ) async {
    final orders = fireStore.collection(_keyCollectionOrders);
    await _run(
      'updateOrder $orderId',
      () => orders.doc(orderId).set(data, SetOptions(merge: true)),
    );
    final doc = await _run(
      'readUpdatedOrder $orderId',
      () => orders.doc(orderId).get(),
    );
    return doc?.data();
  }

  Future<List<Map<String, dynamic>>> getOrders(GetOrdersRequest req) async {
    final orders = fireStore.collection(_keyCollectionOrders);

    Query<Map<String, dynamic>> query = orders;
    if (req.userApp != null) {
      query = query.where(
        'order_by.document_id',
        isEqualTo: req.userApp!.documentId,
      );
    }
    if (req.partnerId != null) {
      query = query.where('partner_id', isEqualTo: req.partnerId);
    }
    if (req.productIds.isNotEmpty) {
      query = query.where('id', whereIn: req.productIds);
    }
    if (req.dateRange != null) {
      query = query
          .where(
            'created_at',
            isGreaterThanOrEqualTo: Timestamp.fromDate(req.dateRange!.start),
          )
          .where(
            'created_at',
            isLessThanOrEqualTo: Timestamp.fromDate(req.dateRange!.end),
          );
    }

    final docs = await _run('getOrders $req', () => query.get());
    if (docs == null) return [];

    final result = docs.docs.map((e) => e.data()).toList();
    _log.info('getOrders', 'count=${result.length}');
    return result;
  }

  Stream<DocumentSnapshot<Object?>> getOrderStream(String orderId) {
    _log.info('getOrderStream', orderId);
    final orders = fireStore.collection(_keyCollectionOrders);
    return orders.doc(orderId).snapshots().handleError((
      Object error,
      StackTrace st,
    ) {
      _log.error(
        'getOrderStream',
        detail: orderId,
        error: error,
        stackTrace: st,
      );
    });
  }

  Stream<List<Map<String, dynamic>>> exposeOrders(GetOrdersRequest req) {
    final orders = fireStore.collection(_keyCollectionOrders);

    Query<Map<String, dynamic>> query = orders;
    if (req.userApp != null) {
      query = query.where(
        'order_by.document_id',
        isEqualTo: req.userApp!.documentId,
      );
    }
    if (req.partnerId != null) {
      query = query.where('partner_id', isEqualTo: req.partnerId);
    }
    if (req.dateRange != null) {
      query = query
          .where(
            'created_at',
            isGreaterThanOrEqualTo: Timestamp.fromDate(req.dateRange!.start),
          )
          .where(
            'created_at',
            isLessThanOrEqualTo: Timestamp.fromDate(req.dateRange!.end),
          );
    }

    _log.info(
      'exposeOrders',
      'partnerId=${req.partnerId} userId=${req.userApp?.documentId}',
    );
    return query.snapshots().map(
      (event) => event.docs.map((element) => element.data()).toList(),
    );
  }

  Stream<Map<String, dynamic>> exposeOrderDetails(String orderId) {
    final orders = fireStore.collection(_keyCollectionOrders);
    _log.info('exposeOrderDetails', orderId);
    return orders.doc(orderId).snapshots().map((event) => event.data() ?? {});
  }

  /// The kurir claim pool: needs-driver orders still `accepted` with no driver
  /// yet. See CONTEXT.md "Pengantaran lewat kurir".
  Stream<List<Map<String, dynamic>>> exposeDriverPool() {
    _log.info('exposeDriverPool', '');
    return fireStore
        .collection(_keyCollectionOrders)
        .where('fulfillment', isEqualTo: 'NEEDS_DRIVER')
        .where('status', isEqualTo: 'ACCEPTED')
        .where('driver_id', isEqualTo: '')
        .snapshots()
        .map((event) => event.docs.map((e) => e.data()).toList());
  }

  /// Orders currently owned by a kurir (claimed / inTransit / delivered).
  Stream<List<Map<String, dynamic>>> exposeDriverOrders(String driverId) {
    _log.info('exposeDriverOrders', driverId);
    return fireStore
        .collection(_keyCollectionOrders)
        .where('driver_id', isEqualTo: driverId)
        .snapshots()
        .map((event) => event.docs.map((e) => e.data()).toList());
  }

  /// Atomically claim a pooled order for a kurir. Returns false if it was
  /// already claimed (lost the race) or is no longer claimable. See CONTEXT.md
  /// "Pool & claim".
  Future<bool> claimOrder(String orderId, Map<String, dynamic> patch) async {
    final ref = fireStore.collection(_keyCollectionOrders).doc(orderId);
    try {
      return await fireStore.runTransaction<bool>((tx) async {
        final snap = await tx.get(ref);
        final data = snap.data();
        if (data == null) return false;
        final claimable =
            data['status'] == 'ACCEPTED' &&
            data['fulfillment'] == 'NEEDS_DRIVER' &&
            (data['driver_id'] == null || data['driver_id'] == '');
        if (!claimable) return false;
        final now = Timestamp.now();
        tx.set(ref, {
          ...patch,
          'status': 'CLAIMED',
          'claimed_at': now,
          'last_update': now,
        }, SetOptions(merge: true));
        return true;
      });
    } catch (e, st) {
      _log.error('claimOrder', detail: orderId, error: e, stackTrace: st);
      return false;
    }
  }

  // ── Drivers ───────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> getDriver(String id) async {
    final drivers = fireStore.collection(_keyCollectionDrivers);
    final doc = await _run('getDriver $id', () => drivers.doc(id).get());
    return doc?.data();
  }

  Stream<Map<String, dynamic>?> exposeDriver(String driverId) {
    _log.info('exposeDriver', driverId);
    return fireStore
        .collection(_keyCollectionDrivers)
        .doc(driverId)
        .snapshots()
        .map((doc) => doc.data());
  }

  /// Admin view: all drivers, optionally filtered by vetting status.
  Stream<List<Map<String, dynamic>>> exposeDrivers({DriverStatus? status}) {
    _log.info('exposeDrivers', status?.name ?? 'all');
    Query<Map<String, dynamic>> query = fireStore.collection(
      _keyCollectionDrivers,
    );
    if (status != null) {
      query = query.where('status', isEqualTo: status.name.toUpperCase());
    }
    return query.snapshots().map(
      (event) => event.docs.map((e) => e.data()).toList(),
    );
  }

  Future<void> setDriver(Driver driver) async {
    final drivers = fireStore.collection(_keyCollectionDrivers);
    await _run(
      'setDriver ${driver.id}',
      () => drivers.doc(driver.id).set(driver.toJson()),
    );
  }

  // ── Partners ──────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> getPartnerKey(String id) async {
    final partners = fireStore.collection(_keyCollectionPartners);
    final doc = await _run('getPartnerKey $id', () => partners.doc(id).get());
    return doc?.data();
  }

  Future<List<Map<String, dynamic>>> getPartners(GetPartnerRequest req) async {
    final partners = fireStore.collection(_keyCollectionPartners);

    Query<Map<String, dynamic>> query = partners;
    if (req.partnerId != null) {
      query = query.where('id', isEqualTo: req.partnerId);
    }
    if (req.limit > 0) {
      query = query.limit(req.limit);
    }

    final result = await _run('getPartners $req', () => query.get());
    final partnerList = result?.docs.map((e) => e.data()).toList() ?? [];
    _log.info('getPartners', 'count=${partnerList.length}');
    return partnerList;
  }

  Stream<Map<String, dynamic>?> exposePartner(String partnerId) {
    _log.info('exposePartner', partnerId);
    return fireStore
        .collection(_keyCollectionPartners)
        .doc(partnerId)
        .snapshots()
        .map((doc) => doc.data());
  }

  /// Admin: stream every partner doc (admin-scale dataset; not paginated).
  Stream<List<Map<String, dynamic>>> exposePartners() {
    _log.info('exposePartners', 'all');
    return fireStore
        .collection(_keyCollectionPartners)
        .snapshots()
        .map((event) => event.docs.map((e) => e.data()).toList());
  }

  /// Mints a fresh Firestore auto-id for a new partner doc, decoupled from the
  /// merchant phone (ADR-0009). The id doubles as the doc key and the `id`
  /// field (see [updatePartner], keyed by `partner.id`).
  String newPartnerId() =>
      fireStore.collection(_keyCollectionPartners).doc().id;

  Future<Map<String, dynamic>?> updatePartner(UpdatePartnerRequest req) async {
    final partners = fireStore.collection(_keyCollectionPartners);
    await _run(
      'updatePartner ${req.partner.id}',
      () => partners.doc(req.partner.id).set(req.partner.toJson()),
    );
    return req.partner.toJson();
  }

  // ── Products ──────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> readProducts() async {
    final products = fireStore.collection(_keyCollectionProducts);
    final docs = await _run('readProducts', products.get);
    final res = docs?.docs.map((e) => e.data()).toList() ?? [];
    _log.info('readProducts', 'count=${res.length}');
    return res;
  }

  Future<Map<String, dynamic>?> createOrUpdateProduct(
    Map<String, dynamic> data,
    String id,
  ) async {
    final products = fireStore.collection(_keyCollectionProducts);
    await _run('createOrUpdateProduct $id', () => products.doc(id).set(data));
    return data;
  }

  Future<bool> deleteProduct(String productId) async {
    final products = fireStore.collection(_keyCollectionProducts);
    await _run(
      'deleteProduct $productId',
      () => products.doc(productId).delete(),
    );
    return true;
  }

  Future<List<Map<String, dynamic>>> getProducts(GetProductRequest req) async {
    final products = fireStore.collection(_keyCollectionProducts);

    Query<Map<String, dynamic>> query = products;
    if (req.productId.isNotEmpty) {
      query = query.where('id', isEqualTo: req.productId);
    }
    if (req.partnerId.isNotEmpty) {
      query = query.where('partner_id', isEqualTo: req.partnerId);
    }
    if (req.limit > 0) {
      query = query.limit(req.limit);
    }

    final docs = await _run('getProducts $req', () => query.get());
    final result = docs?.docs.map((e) => e.data()).toList() ?? [];
    _log.info('getProducts', 'count=${result.length}');
    return result;
  }

  Stream<List<Map<String, dynamic>>> exposeProducts(GetProductRequest req) {
    final products = fireStore.collection(_keyCollectionProducts);

    Query<Map<String, dynamic>> query = products;
    if (req.partnerId.isNotEmpty) {
      query = query.where('partner_id', isEqualTo: req.partnerId);
    }
    if (req.limit > 0) {
      query = query.limit(req.limit);
    }

    _log.info(
      'exposeProducts',
      'partnerId=${req.partnerId} limit=${req.limit}',
    );
    return query.snapshots().map(
      (event) => event.docs.map((element) => element.data()).toList(),
    );
  }

  // ── Notifications ─────────────────────────────────────────────────────

  Future<String> createNotification({
    required String userId,
    required Map<String, dynamic> data,
  }) async {
    final col = fireStore.collection(_keyCollectionNotifications);
    final docRef = col.doc();
    final docData = {...data, 'user_id': userId, 'id': docRef.id};
    await _run('createNotification', () => docRef.set(docData));
    return docRef.id;
  }

  Future<List<Map<String, dynamic>>> getUserNotifications(String userId) async {
    final col = fireStore.collection(_keyCollectionNotifications);
    final docs = await _run(
      'getUserNotifications $userId',
      () => col
          .where('user_id', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .get(),
    );
    if (docs == null) return [];

    final result = docs.docs.map((e) => e.data()).toList();
    _log.info('getUserNotifications', 'count=${result.length}');
    return result;
  }

  Stream<List<Map<String, dynamic>>> streamUserNotifications(String userId) {
    _log.info('streamUserNotifications', userId);
    final col = fireStore.collection(_keyCollectionNotifications);
    return col
        .where('user_id', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((e) => e.data()).toList())
        .handleError((Object error, StackTrace st) {
          _log.error(
            'streamUserNotifications',
            detail: userId,
            error: error,
            stackTrace: st,
          );
        });
  }

  Stream<int> streamUnreadNotificationCount(String userId) {
    _log.info('streamUnreadNotificationCount', userId);
    final col = fireStore.collection(_keyCollectionNotifications);
    return col
        .where('user_id', isEqualTo: userId)
        .where('is_read', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length)
        .handleError((Object error, StackTrace st) {
          _log.error(
            'streamUnreadNotificationCount',
            detail: userId,
            error: error,
            stackTrace: st,
          );
        });
  }

  Future<void> markNotificationAsRead({required String notificationId}) async {
    final col = fireStore.collection(_keyCollectionNotifications);
    await _run(
      'markNotificationAsRead $notificationId',
      () => col.doc(notificationId).update({'is_read': true}),
    );
  }

  Future<void> markAllNotificationsAsRead(String userId) async {
    final col = fireStore.collection(_keyCollectionNotifications);
    final docs = await _run(
      'markAllNotificationsAsRead query $userId',
      () => col
          .where('user_id', isEqualTo: userId)
          .where('is_read', isEqualTo: false)
          .get(),
    );
    if (docs == null || docs.docs.isEmpty) return;

    // Use batch write for atomic + efficient bulk update
    final batch = fireStore.batch();
    for (final doc in docs.docs) {
      batch.update(doc.reference, {'is_read': true});
    }
    await _run(
      'markAllNotificationsAsRead batch ${docs.docs.length} docs',
      batch.commit,
    );
  }

  Future<void> deleteNotification(String notificationId) async {
    final col = fireStore.collection(_keyCollectionNotifications);
    await _run(
      'deleteNotification $notificationId',
      () => col.doc(notificationId).delete(),
    );
  }
}
