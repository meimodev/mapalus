/// Runs the real repos against the local Supabase stack. Start it with `supabase start`, then:
///   SUPABASE_LOCAL=http://127.0.0.1:56321 fvm flutter test test/supabase_stack_test.dart
/// Skipped otherwise. Leaves its rows behind; `supabase db reset` removes them.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart' show DateTimeRange, DateUtils;
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;
import 'package:uuid/uuid.dart';

import 'support/fake_login.dart';

final _url = Platform.environment['SUPABASE_LOCAL'] ?? '';
final _run = DateTime.now().microsecondsSinceEpoch % 100000000;
final _logger = LoggingService(
  minimumLevel: LogLevel.error,
).logger(LogCategory.general);

/// One phone: its own login, connection and repos.
class Phone {
  Phone(
    String name,
    String suffix, {
    String? email,
    bool verified = false,
    this.network,
  }) : login = FakeFirebaseUser(
         '$name-$_run',
         phoneNumber: email == null ? '+62$suffix$_run' : null,
         email: email,
         emailVerified: verified,
       );

  final FakeFirebaseUser login;
  final Network? network;
  final firebase = FakeFirebaseAuth();
  final local = FakeLocalStorage();

  late final client = SupabaseClient(
    network?.url ?? _url,
    localToken({'role': 'anon'}),
    accessToken: () async => firebase.currentUser?.getIdToken(),
  );
  late final db = SupabaseService(client, logger: _logger);
  late final storage = OnlineStorageService(client, db);
  late final auth = AuthRepo(firebase, db, local, logger: _logger);
  late final users = UserRepo(db, auth, local, storage, logger: _logger);
  late final orders = OrderRepo(db: db, localStorageService: local);
  late final partners = PartnerRepo(db, storage);
  late final products = ProductRepo(db, storage);
  late final drivers = DriverRepo(db, storage);
  late final addresses = AddressRepo(db);
  late final notifications = NotificationRepo(db);
  late final app = AppRepo(db, logger: _logger);
  late final balances = BalanceRepo(db, storage);

  String get uid => login.uid;

  Future<Session> signIn() async {
    final settled = users.sessionStream.firstWhere(
      (s) =>
          s.status != SessionStatus.loading && s.status != SessionStatus.guest,
    );
    firebase.signInAs(login);
    return settled.timeout(const Duration(seconds: 10));
  }

  Future<void> signUp(String name) async {
    expect((await signIn()).status, SessionStatus.register);
    await users.register(name: name);
  }

  Future<void> close() async {
    users.dispose();
    auth.dispose();
    await db.closeLiveStreams();
    await client.dispose();
  }
}

/// A connection to the stack that can be cut, like a phone losing signal.
class Network {
  late ServerSocket _server;
  final _open = <Socket>{};

  String get url => 'http://127.0.0.1:${_server.port}';

  Future<void> start([int port = 0]) async {
    _server = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
    _server.listen((phone) async {
      final stack = await Socket.connect('127.0.0.1', Uri.parse(_url).port);
      _open.addAll([phone, stack]);
      for (final (from, to) in [(phone, stack), (stack, phone)]) {
        from.listen(to.add, onDone: to.destroy, onError: (_) => to.destroy());
        unawaited(to.done.catchError((_) {}));
      }
    });
  }

  Future<void> cut() async {
    await _server.close();
    for (final socket in _open) {
      socket.destroy();
    }
    _open.clear();
  }

  Future<void> restore() => start(_server.port);
}

/// Collects a live list, so a test can wait for a state instead of guessing a delay.
class Live<T> {
  Live(Stream<T> stream) {
    _sub = stream.listen(
      (value) {
        latest = value;
        emitted++;
        _changed.add(null);
      },
      onError: errors.add,
      onDone: () => done = true,
    );
  }

  late final StreamSubscription<T> _sub;
  final _changed = StreamController<void>.broadcast();
  final errors = <Object>[];
  T? latest;
  var emitted = 0;
  var done = false;

  Future<void> until(bool Function(T value) ok, String what) async {
    final deadline = DateTime.now().add(const Duration(seconds: 12));
    while (latest == null || !ok(latest as T)) {
      final left = deadline.difference(DateTime.now());
      if (left.isNegative) fail('never saw: $what (latest: $latest)');
      await _changed.stream.first.timeout(left, onTimeout: () {});
    }
  }

  /// Changes made before the database started sending them are found by the refetch, so wait for
  /// quiet before testing that a *change* arrives.
  Future<void> settle() async {
    var seen = -1;
    while (seen != emitted) {
      seen = emitted;
      await Future<void>.delayed(const Duration(milliseconds: 1500));
    }
  }

  Future<void> cancel() => _sub.cancel();
}

Matcher fails(String code) =>
    throwsA(isA<AppException>().having((e) => e.code, 'code', code));

void main() {
  if (_url.isEmpty) {
    test('local Supabase stack', () {}, skip: 'set SUPABASE_LOCAL to run');
    return;
  }

  final admin = Phone('admin', '811');
  final merchant = Phone('merchant', '812');
  final rival = Phone('rival', '813');
  final consumer = Phone('consumer', '814');
  final network = Network();
  final courier = Phone('courier', '815', network: network);
  final courier2 = Phone('courier2', '816');
  final guest = Phone('guest', '817');
  final everyone = [admin, merchant, rival, consumer, courier, courier2, guest];

  late Partner shop;
  late Product rice;
  late List<DeliveryTime> slots;
  late DeliveryModifiers fees;
  var charged = const BalanceSettings();

  OrderApp cart(double quantity, {double wrongBy = 0, String? id}) {
    // As many decimals as a real map point has.
    const home = Location(
      latitude: 1.5000014990764123,
      longitude: 124.86009908986092,
      place: 'Rumah',
    );
    final slot = slots.firstWhere((s) => s.name == DeliveryTimeName.morning);
    final distance = Utils.calculateDistance(
      originLatitude: shop.location!.latitude,
      originLongitude: shop.location!.longitude,
      destinationLatitude: home.latitude,
      destinationLongitude: home.longitude,
    );
    final fee = fees.chargedFee(
      distanceKm: distance,
      weightGram: rice.weight * quantity,
      slotDiscount: slot.discount,
    );
    final total =
        lineTotal(quantity, rice.price) +
        fee +
        charged.chargedServiceFee +
        wrongBy;
    final orderId = id ?? const Uuid().v4();
    final now = DateTime.now();
    return OrderApp(
      id: orderId,
      products: [ProductOrder(product: rice, quantity: quantity)],
      partnerId: shop.id,
      status: OrderStatus.placed,
      lastUpdate: now,
      createdAt: now,
      orderBy: consumer.users.signedUserOrNull!,
      totalAmount: total,
      payment: Payment(
        id: '',
        orderId: orderId,
        method: PaymentMethod.cash,
        status: PaymentStatus.placed,
        lastUpdate: now,
        createdAt: now,
        amount: total,
      ),
      delivery: OrderDelivery(
        id: '',
        orderId: orderId,
        weight: rice.weight * quantity,
        price: fee,
        distance: distance,
        status: DeliveryStatus.placed,
        selectedTime: slot,
        selectedDate: now,
        lastUpdate: now,
        destination: home,
      ),
    );
  }

  Future<OrderApp> place(double quantity) =>
      consumer.orders.createOrder(PostOrderRequest(order: cart(quantity)));

  setUpAll(() async {
    await network.start();
    // Admins are added by hand, so the test does it with the local service key.
    final service = SupabaseClient(
      _url,
      localToken({'role': 'service_role'}),
      accessToken: () async => localToken({'role': 'service_role'}),
    );
    await service.from('admins').insert({'user_id': admin.uid});
    await service.dispose();

    await Future.wait([
      admin.signIn(),
      consumer.signUp('Konsumen'),
      rival.signUp('Pesaing'),
      courier.signUp('Kurir'),
      courier2.signUp('Kurir Dua'),
    ]);
    shop = await admin.partners.createPartner(
      Partner(id: '', name: 'Warung $_run', category: 'Makanan'),
      merchantPhone: merchant.login.phoneNumber,
    );
  });

  tearDownAll(() async {
    await Future.wait(everyone.map((p) => p.close()));
    await network.cut();
  });

  test('a guest sees the catalogue and nothing else', () async {
    expect(await guest.partners.readPartnersForHome(), isNotEmpty);
    expect(
      await guest.products.readProducts(const GetProductRequest()),
      isNotEmpty,
    );
    expect(await guest.products.getCategories(), contains('Laundry'));
    fees = (await guest.app.getDeliveryModifiers())!;
    charged = await guest.app.getBalanceSettings();
    slots = await guest.app.getDeliveryTimes();
    expect(slots, hasLength(4));
    await expectLater(
      guest.orders.readOrders(const GetOrdersRequest()),
      throwsA(isA<AppException>()),
    );
    await expectLater(
      guest.partners.updatePartner(UpdatePartnerRequest(partner: shop)),
      throwsA(isA<AppException>()),
    );
  });

  test('only admins are admins', () async {
    expect(await admin.users.isAdmin(), isTrue);
    expect(await consumer.users.isAdmin(), isFalse);
    await expectLater(
      consumer.partners.setActive(shop.id, false),
      fails('not_admin'),
    );
  });

  test('the invited merchant gets the shop and edits it', () async {
    final session = await merchant.signIn();
    expect(session.status, SessionStatus.signedIn);
    expect(session.user!.partnerId, shop.id);
    final logins = await admin.users.readShopLogins(shop.id);
    expect(logins.map((u) => u.id), [merchant.uid]);
    expect(await consumer.users.readShopLogins(shop.id), isEmpty);

    shop = await merchant.partners.updatePartner(
      UpdatePartnerRequest(
        partner: shop.copyWith(
          openHour: '08:00',
          location: const Location(
            latitude: 1.4748,
            longitude: 124.8421,
            place: 'Manado',
          ),
        ),
      ),
    );
    expect(shop.location!.place, 'Manado');
    // Refused by row security, which the database itself reports as success.
    await expectLater(
      rival.partners.updatePartner(UpdatePartnerRequest(partner: shop)),
      fails('not_found'),
    );
  });

  test('the shop sets its days, closes by hand and opens again', () async {
    const days = {6: (open: '09:00', close: '15:00'), 7: null};
    final saved = await merchant.partners.setHours(
      shop.copyWith(dayHours: days),
    );
    expect(saved.dayHours, days);
    await merchant.partners.setHours(shop);

    Future<bool> open() async =>
        (await guest.partners.fetchPartner(shop.id))!.isOpenAt(DateTime.now());
    await merchant.partners.setOpen(false);
    expect(await open(), isFalse);
    await merchant.partners.setOpen(true);
    expect(await open(), isTrue);
  });

  test('products appear, change and disappear live', () async {
    final live = Live(
      merchant.products.readProductsStream(
        GetProductRequest(partnerId: shop.id),
      ),
    );
    await live.settle();
    final draft = Product(
      id: const Uuid().v4(),
      name: 'Nasi',
      price: 15500,
      weight: 350,
      unit: ProductUnit.serve,
      type: ProductType.food,
    );
    await merchant.products.createProduct(draft.copyWith(price: 1), shop.id);
    // Saving again after a lost answer changes the same product.
    rice = await merchant.products.createProduct(draft, shop.id);
    expect(rice.price, 15500);
    await live.until((p) => p.length == 1, 'new product');
    rice = await merchant.products.updateProduct(rice.copyWith(price: 15750));
    await live.until((p) => p.single.price == 15750, 'new price');
    expect(rice.type, ProductType.food);
    rice = await merchant.products.updateProduct(
      rice.copyWith(stockCount: 100),
      seenStock: 0,
    );
    expect(rice.stockCount, 100);

    // The stock alone, and never over a change this phone has not seen.
    final seen = rice;
    rice = await merchant.products.setStock(
      seen.copyWith(name: 'Tidak ikut tersimpan'),
      98,
    );
    expect(rice.stockCount, 98);
    expect(rice.name, 'Nasi');
    await expectLater(
      merchant.products.setStock(seen, 120),
      fails('stock_changed'),
    );
    await expectLater(
      merchant.products.updateProduct(
        seen.copyWith(name: 'Tidak tersimpan', stockCount: 120),
        seenStock: 100,
      ),
      fails('stock_changed'),
    );
    rice = (await merchant.products.readProduct(rice.id))!;
    expect((rice.name, rice.stockCount), ('Nasi', 98));
    rice = await merchant.products.setStock(rice, 100);
    expect(rice.stockCount, 100);
    expect(rice.createdAt!.difference(DateTime.now()).inMinutes.abs(), 0);

    final extra = await merchant.products.createProduct(
      Product(id: const Uuid().v4(), name: 'Sementara', price: 1),
      shop.id,
    );
    await live.until((p) => p.length == 2, 'second product');
    await expectLater(
      rival.products.createProduct(extra, shop.id),
      throwsA(isA<AppException>()),
    );

    final all = await guest.products.readProducts(const GetProductRequest());
    guest.db.pageSize = 2;
    final paged = await guest.products.readProducts(const GetProductRequest());
    guest.db.pageSize = 1000;
    expect(all.length, greaterThan(2));
    expect(paged.map((p) => p.id), all.map((p) => p.id));
    await expectLater(
      rival.products.deleteProduct(extra.id),
      fails('not_found'),
    );
    await merchant.products.deleteProduct(extra.id);
    await live.until((p) => p.length == 1, 'deleted product gone');
    await live.cancel();
  });

  test('images: upload, replace, delete, and never in another shop', () async {
    final file = File('${Directory.systemTemp.path}/mapalus-$_run.jpg')
      ..writeAsBytesSync([0xFF, 0xD8, 0xFF, 1]);
    addTearDown(file.deleteSync);
    Future<List<int>> download(String url) async {
      final response = await (await HttpClient().getUrl(
        Uri.parse(url),
      )).close();
      expect(response.statusCode, 200);
      return response.expand((b) => b).toList();
    }

    final first = await merchant.partners.uploadImage(file, shop.id);
    expect(await download(first), [0xFF, 0xD8, 0xFF, 1]);
    file.writeAsBytesSync([0xFF, 0xD8, 0xFF, 2]);
    final second = await merchant.partners.uploadImage(file, shop.id);
    expect(second, isNot(first));
    expect(await download(second), [0xFF, 0xD8, 0xFF, 2]);

    await expectLater(
      rival.partners.uploadImage(file, shop.id),
      throwsA(isA<AppException>()),
    );
    expect(await rival.partners.deleteImage(shop.id), isFalse);
    expect(await merchant.partners.deleteImage(shop.id), isTrue);
  });

  test('profile and addresses', () async {
    final me = consumer.users.signedUserOrNull!;
    await consumer.users.updateProfile((me) => me.copyWith(notifyPromo: false));
    expect(consumer.local.user!.notifyPromo, isFalse);

    SavedAddress blank() =>
        SavedAddress(id: const Uuid().v4(), label: 'Rumah', address: 'Jl. A');
    final home = await consumer.addresses.add(
      blank().copyWith(isPrimary: true),
    );
    await consumer.addresses.add(home); // sent again after a lost answer
    final work = await consumer.addresses.add(
      blank().copyWith(label: 'Kantor', isPrimary: true, lat: 1.5, lng: 124.8),
    );
    final all = await consumer.addresses.listForUser(me.id);
    expect(all, hasLength(2));
    expect(all.singleWhere((a) => a.isPrimary).id, work.id);
    expect(all.singleWhere((a) => a.id == home.id).lat, isNull);
    await consumer.addresses.delete(home.id);
    expect(await consumer.addresses.listForUser(me.id), hasLength(1));
  });

  test('couriers wait for the admin', () async {
    final live = Live(courier.drivers.watchDriver(courier.uid));
    await live.settle();
    final file = File('${Directory.systemTemp.path}/mapalus-id-$_run.jpg')
      ..writeAsBytesSync([0xFF, 0xD8, 0xFF, 1]);
    addTearDown(file.deleteSync);
    final photos = {for (final photo in IdPhoto.values) photo: file};
    for (final phone in [courier, courier2]) {
      final driver = await phone.drivers.register(
        Driver(
          id: phone.uid,
          name: 'Kurir',
          phone: phone.login.phoneNumber!,
          bank: 'BRI',
          accountNumber: '5123010045',
          accountOwner: 'Kurir Uji',
          createdAt: DateTime.now(),
        ),
        photos,
      );
      expect(driver.accountNumber, '5123010045');
      expect(driver.status, DriverStatus.pending);
    }
    final pending = await admin.drivers
        .watchDrivers(status: DriverStatus.pending)
        .first;
    expect(pending.map((d) => d.id), containsAll([courier.uid, courier2.uid]));
    // The Kurir page must not have them: they are approved beside their ID photos.
    final decided = await admin.drivers.watchDecided(limit: 100000).first;
    expect(
      decided.map((d) => d.id).toSet().intersection({
        courier.uid,
        courier2.uid,
      }),
      isEmpty,
    );
    // Only the kurir and an admin can open the ID photos, and after the decision only the admin.
    for (final photo in IdPhoto.values) {
      Future<List<int>?> seenBy(Phone who) =>
          who.drivers.idPhoto(courier.uid, photo);
      expect(await seenBy(admin), file.readAsBytesSync());
      expect(await seenBy(courier), file.readAsBytesSync());
      for (final other in [courier2, merchant, consumer]) {
        expect(await seenBy(other), isNull);
      }
    }
    for (final phone in [courier, courier2]) {
      await admin.drivers.setStatus(phone.uid, DriverStatus.approved);
    }
    expect(await courier.drivers.idPhoto(courier.uid, IdPhoto.ktp), isNull);
    expect(await admin.drivers.idPhoto(courier2.uid, IdPhoto.ktp), isNotNull);
    await admin.drivers.deleteIdPhotos(courier.uid); // they asked for it
    for (final photo in IdPhoto.values) {
      expect(await admin.drivers.idPhoto(courier.uid, photo), isNull);
    }
    await expectLater(
      courier.storage.uploadPrivate(
        file,
        'courier-ids',
        '${courier.uid}/ktp.jpg',
      ),
      throwsA(isA<AppException>()),
    );
    await live.until((d) => d?.status == DriverStatus.approved, 'approval');
    // The admin puts the details right, and the kurir cannot.
    final motor = Driver(
      id: courier.uid,
      name: 'Kurir',
      vehicle: 'Honda Beat',
      bank: 'BCA',
      accountNumber: '1234567890',
      accountOwner: 'Kurir Uji',
      createdAt: DateTime.now(),
    );
    await expectLater(
      courier.drivers.updateDetails(motor),
      throwsA(isA<AppException>()),
    );
    await admin.drivers.updateDetails(motor);
    await live.until(
      (d) => d?.vehicle == 'Honda Beat' && d?.bank == 'BCA',
      'the new motorcycle and bank account',
    );
    // Lists: the search takes the text as it is, and the last decision is first.
    final name = '100%_"K\\,$_run"';
    await admin.drivers.updateDetails(motor.copyWith(name: name));
    Future<List<String>> found(String search) async => [
      for (final d
          in await admin.drivers.watchDecided(search: search, limit: 5).first)
        d.id,
    ];
    expect(await found(name.toLowerCase()), [courier.uid]);
    expect(await found('100__"K\\,$_run"'), isEmpty);
    final latest = await admin.drivers
        .watchDecided(latest: true, limit: 2)
        .first;
    expect(latest.map((d) => d.id), [courier2.uid, courier.uid]);
    await admin.drivers.updateDetails(motor); // a plain name in the local data
    await live.cancel();
  });

  test('prices: Dart and the database agree, or the order is refused', () async {
    await expectLater(
      consumer.orders.createOrder(PostOrderRequest(order: cart(2, wrongBy: 1))),
      fails('price_changed'),
    );
    final order = cart(1.35);
    final placed = await consumer.orders.createOrder(
      PostOrderRequest(order: order),
    );
    expect(placed.totalAmount, order.totalAmount);
    expect(placed.sameContentsAs(order), isTrue);
    // A retry after a lost answer returns the same order.
    final again = await consumer.orders.createOrder(
      PostOrderRequest(order: order),
    );
    expect(again.id, placed.id);
    expect(again.createdAt, placed.createdAt);
    // Changed before sending again: the first order stands, and the app can tell.
    final edited = cart(2, id: order.id);
    final first = await consumer.orders.createOrder(
      PostOrderRequest(order: edited),
    );
    expect(first.totalAmount, placed.totalAmount);
    expect(first.sameContentsAs(edited), isFalse);
    final rejected = await merchant.orders.rejectOrder(placed.id, 'Habis');
    expect(rejected.status, OrderStatus.rejected);
    expect(rejected.cancelReason, 'Habis');
  });

  test('stock follows orders, and other edits leave it alone', () async {
    Future<int> left() async =>
        (await merchant.products.readProduct(rice.id))!.stockCount;
    final before = await left();
    final order = await place(2);
    expect(await left(), before - 2);
    // `rice` still says 100, as on a phone that opened the product earlier.
    await merchant.products.updateProduct(rice);
    expect(await left(), before - 2);
    await expectLater(
      place(before.toDouble()),
      throwsA(
        isA<AppException>().having(
          (e) => e.message,
          'message',
          'Stok tidak cukup: Nasi, sisa ${before - 2}',
        ),
      ),
    );
    await consumer.orders.cancelMyOrder(order.id);
    expect(await left(), before);
  });

  test('a whole order, live on every phone', () async {
    final incoming = Live(
      merchant.orders.readOrdersStream(
        GetOrdersRequest(
          partnerId: shop.id,
          dateRange: DateTimeRange(
            start: DateTime.now().subtract(const Duration(hours: 1)),
            end: DateTime.now().add(const Duration(hours: 1)),
          ),
        ),
      ),
    );
    final pool = Live(courier.orders.readDriverPoolStream());
    final mine = Live(courier.orders.readDriverOrdersStream(courier.uid));
    final unread = Live(consumer.notifications.streamHasUnread(consumer.uid));
    await Future.wait([incoming.settle(), pool.settle(), mine.settle()]);

    final order = await place(3);
    expect(order.confirmedAt, isNull);
    expect(order.driverId, '');
    await incoming.until((o) => o.any((e) => e.id == order.id), 'new order');

    final detail = Live(consumer.orders.readOrderDetailStream(order.id));
    await detail.settle();
    Future<void> consumerSees(OrderStatus status) =>
        detail.until((o) => o.status == status, 'consumer sees $status');

    await expectLater(
      rival.orders.acceptOrder(order.id),
      fails('order_not_available'),
    );
    await merchant.orders.acceptOrder(order.id);
    await consumerSees(OrderStatus.accepted);
    await pool.until((o) => o.any((e) => e.id == order.id), 'order in pool');
    final offered = pool.latest!.singleWhere((e) => e.id == order.id);
    expect(offered.partnerName, order.partnerName);
    expect(offered.deliveryFee, order.deliveryFee);
    Future<OrderApp> courierOpens() =>
        courier.orders.readOrderDetailStream(order.id).first;
    await expectLater(courierOpens(), fails('not_found'));

    expect(await courier.orders.claimOrder(order.id), isTrue);
    final claimed = await courierOpens();
    expect(claimed.orderBy.phone, order.orderBy.phone);
    expect(claimed.delivery!.destination, order.delivery!.destination);
    expect(await courier2.orders.claimOrder(order.id), isFalse);
    await pool.until((o) => o.every((e) => e.id != order.id), 'left the pool');
    await mine.until((o) => o.any((e) => e.id == order.id), 'courier has it');

    await courier.orders.releaseOrder(order.id);
    await pool.until((o) => o.any((e) => e.id == order.id), 'back in pool');
    await mine.until((o) => o.isEmpty, 'courier no longer has it');
    await expectLater(courierOpens(), fails('not_found'));
    expect(await courier.orders.claimOrder(order.id), isTrue);

    await courier.orders.markInTransit(order.id);
    await consumerSees(OrderStatus.inTransit);
    await courier.orders.markDelivered(order.id);
    await consumerSees(OrderStatus.delivered);
    final rated = await consumer.orders.rateOrder(
      order.id,
      productRates: {order.products.first.product.id: 5},
      driverRate: 4,
      tags: ['Ramah'],
    );
    expect(rated.status, OrderStatus.finished);
    expect(rated.rating!.driverRate, 4);
    expect((await consumer.drivers.getDriver(courier.uid))?.rating ?? 4, 4);

    await unread.until((some) => some, 'notifications');
    await consumer.notifications.markAllAsRead(consumer.uid);
    await unread.until((some) => !some, 'all read');
    final list = await consumer.notifications
        .streamNotifications(consumer.uid, limit: 50)
        .first;
    await consumer.notifications.deleteNotification(list.first.id);

    for (final live in [incoming, pool, mine, unread, detail]) {
      expect(live.errors, isEmpty);
      await live.cancel();
    }
  });

  test('long lists: what is open always, what ended in parts', () async {
    Future<List<String>> customer(int past) async => [
      for (final order
          in await consumer.orders
              .readCustomerOrdersStream(consumer.uid, past: past)
              .first)
        order.id,
    ];
    // The oldest of the three, and still open.
    final open = await place(1);
    final older = await place(1);
    final canceled = await place(1);
    await consumer.orders.cancelMyOrder(canceled.id);
    await consumer.orders.cancelMyOrder(older.id);
    final brought = await place(1);
    await merchant.orders.acceptOrder(brought.id);
    expect(await courier.orders.claimOrder(brought.id), isTrue);

    final some = await customer(1);
    expect(some.take(3), [brought.id, canceled.id, open.id]);
    expect((await customer(2)).length, greaterThan(some.length));

    final queue = await merchant.orders.readShopQueueStream(shop.id).first;
    expect(queue.map((o) => o.id), containsAll(some.take(3)));

    Future<CourierHistory> history(int limit) =>
        courier.orders.readCourierHistory(limit: limit);
    final before = await history(1);
    await courier.orders.markInTransit(brought.id);
    await courier.orders.markDelivered(brought.id);
    final after = await history(1);
    expect(after.trips.single.id, brought.id);
    expect(after.delivered, before.delivered + 1);
    expect(after.earned, before.earned + brought.deliveryFee);
    expect(after.days.keys, [DateUtils.dateOnly(DateTime.now())]);
    final today = await courier.orders
        .readDriverOrdersStream(courier.uid)
        .first;
    expect(today.map((o) => o.id), contains(brought.id));

    await merchant.orders.rejectOrder(open.id, 'Habis');
    await consumer.orders.rateOrder(brought.id, productRates: {rice.id: 5});
  });

  test('balances: top-up, claim, sale, unpaid order, payout', () async {
    final before = charged;
    final BalanceOwner kurir = (driverId: courier.uid, partnerId: null);
    final BalanceOwner toko = (driverId: null, partnerId: shop.id);
    await expectLater(
      courier.app.setBalanceSettings(before),
      throwsA(isA<AppException>()),
    );
    charged = const BalanceSettings(
      active: true,
      serviceFee: 3000,
      commissionRate: 0.15,
    );
    await admin.app.setBalanceSettings(charged);
    addTearDown(() async {
      charged = before;
      await admin.app.setBalanceSettings(before);
    });

    final mine = Live(courier.balances.watch(kurir));
    final sales = Live(merchant.balances.watch(toko));
    // The console has both open at once.
    final sums = Live(
      admin.balances.watchAccounts(shops: false, limit: 100000),
    );
    final account = Live(admin.balances.watch(kurir));
    await Future.wait([
      for (final live in [mine, sales, sums, account]) live.settle(),
    ]);
    final start = mine.latest!.amount;
    final sold = sales.latest!.amount;

    final sent = cart(2);
    final order = await consumer.orders.createOrder(
      PostOrderRequest(order: sent),
    );
    expect((order.serviceFee, order.commissionRate), (3000, 0.15));
    final again = await consumer.orders.createOrder(
      PostOrderRequest(order: sent),
    );
    expect(again.id, order.id);
    expect(again.sameContentsAs(sent), isTrue);
    await merchant.orders.acceptOrder(order.id);
    final cut = order.totalAmount - order.deliveryFee;
    final pool = Live(courier.orders.readDriverPoolStream());
    await pool.until((o) => o.any((e) => e.id == order.id), 'order in pool');
    expect(pool.latest!.singleWhere((o) => o.id == order.id).amount, cut);
    await pool.cancel();
    await expectLater(
      courier.orders.claimOrder(order.id),
      fails('balance_too_low'),
    );

    final id = const Uuid().v4();
    Future<BalanceEntry> topUp(Phone who) => who.balances.record(
      id,
      owner: kurir,
      kind: BalanceKind.topUp,
      amount: 100000,
      reference: 'UJI-$_run',
    );
    await expectLater(topUp(courier), fails('not_admin'));
    await topUp(admin);
    await topUp(admin); // sent again after a lost answer
    await mine.until((b) => b.amount == start + 100000, 'topped up once');
    await sums.until(
      (all) => all.accounts.any(
        (a) => a.owner == kurir && a.amount == start + 100000,
      ),
      'the list follows',
    );
    await account.until((b) => b.amount == start + 100000, 'so does the page');

    expect(await courier.orders.claimOrder(order.id), isTrue);
    await mine.until((b) => b.amount == start + 100000 - cut, 'cut');
    expect(mine.latest!.entries.first.kind, BalanceKind.claim);
    expect((await courier.orders.markInTransit(order.id)).courierCut, cut);
    await sales.until((b) => b.amount == sold + order.shopIncome, 'sale');

    await expectLater(
      courier.orders.closeUnpaid(order.id, 'Tidak bayar'),
      fails('not_admin'),
    );
    final closed = await admin.orders.closeUnpaid(order.id, 'Tidak bayar');
    expect(closed.status, OrderStatus.canceled);
    await mine.until(
      (b) => b.amount == start + 100000 + order.deliveryFee,
      'cut and ongkir back',
    );
    expect(sales.latest!.amount, sold + order.shopIncome);

    await admin.balances.record(
      const Uuid().v4(),
      owner: toko,
      kind: BalanceKind.payout,
      amount: sold + order.shopIncome,
      reference: 'UJI-BAYAR-$_run',
    );
    await sales.until((b) => b.amount == 0, 'paid out');
    // The console's list: a shop without money is in it, highest first, and everyone sees only their own.
    final toShops = await admin.balances
        .watchAccounts(shops: true, limit: 100000)
        .first;
    expect(toShops.accounts.where((a) => a.owner == toko).single.amount, 0);
    final amounts = [for (final a in toShops.accounts) a.amount];
    expect(amounts, [...amounts]..sort((a, b) => b.compareTo(a)));
    final couriers = await admin.balances
        .watchAccounts(shops: false, limit: 100000)
        .first;
    expect(
      couriers.accounts.singleWhere((a) => a.owner == kurir).amount,
      mine.latest!.amount,
    );
    expect(couriers.owed, toShops.owed);
    expect(
      (await rival.balances.watchAccounts(shops: false, limit: 9).first).owed,
      0,
    );
    expect((await rival.balances.watch(kurir).first).entries, isEmpty);
    for (final live in [mine, sales, sums, account]) {
      expect(live.errors, isEmpty);
      await live.cancel();
    }
  });

  test('a courier tops up: with a proof, confirmed or rejected', () async {
    final BalanceOwner kurir = (driverId: courier.uid, partnerId: null);
    final proof = File('${Directory.systemTemp.path}/mapalus-proof-$_run.jpg')
      ..writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xE0]);
    addTearDown(proof.deleteSync);
    final balance = Live(courier.balances.watch(kurir));
    final mine = Live(courier.balances.watchTopUps(owner: kurir));
    final queue = Live(
      admin.balances.watchTopUps(statuses: const [TopUpStatus.pending]),
    );
    await Future.wait([
      for (final live in [balance, mine, queue]) live.settle(),
    ]);
    final start = balance.latest!.amount;
    Future<void> ask(String id) => courier.balances.requestTopUp(
      id,
      owner: kurir,
      amount: 50000,
      proof: proof,
    );
    TopUp own(String id) => mine.latest!.singleWhere((t) => t.id == id);
    Future<TopUp> queued(String id) async {
      await queue.until((all) => all.any((t) => t.id == id), 'in the queue');
      return queue.latest!.singleWhere((t) => t.id == id);
    }

    final first = const Uuid().v4();
    await ask(first);
    await ask(first); // sent again after a lost answer
    final waiting = await queued(first);
    expect(await admin.balances.topUpProof(kurir), hasLength(4));
    expect(await rival.balances.topUpProof(kurir), isNull);
    expect(await rival.balances.watchTopUps().first, isEmpty);
    // The proof of a request that waits cannot be replaced.
    await expectLater(ask(const Uuid().v4()), throwsA(isA<AppException>()));
    await expectLater(
      courier.balances.confirmTopUp(waiting, reference: 'X'),
      fails('not_admin'),
    );
    await expectLater(
      admin.balances.confirmTopUp(waiting, reference: ''),
      fails('reference_required'),
    );
    expect(await admin.balances.topUpProof(kurir), isNotNull);
    await admin.balances.confirmTopUp(waiting, reference: 'UJI-ISI-$_run');
    await balance.until((b) => b.amount == start + 50000, 'added, once');
    await mine.until(
      (all) => all.any((t) => t.id == first && t.settledAt != null),
      'told that it was added',
    );
    expect(own(first).status, TopUpStatus.confirmed);
    expect(await admin.balances.topUpProof(kurir), isNull);
    await courier.balances.markTopUpSeen(first);
    await mine.until((all) => all.any((t) => t.id == first && t.seen), 'read');

    final second = const Uuid().v4();
    await ask(second);
    await admin.balances.rejectTopUp(
      await queued(second),
      reason: 'Uang belum masuk',
    );
    await mine.until(
      (all) => all.any((t) => t.id == second && t.reason == 'Uang belum masuk'),
      'told why not',
    );
    expect(balance.latest!.amount, start + 50000);
    // As it was, for the tests after this one.
    await admin.balances.record(
      const Uuid().v4(),
      owner: kurir,
      kind: BalanceKind.payout,
      amount: 50000,
      reference: 'UJI-ISI2-$_run',
    );
    for (final live in [balance, mine, queue]) {
      expect(live.errors, isEmpty);
      await live.cancel();
    }
  });

  test('a shop tops up the same way', () async {
    final BalanceOwner toko = (driverId: null, partnerId: shop.id);
    final proof = File('${Directory.systemTemp.path}/mapalus-toko-$_run.jpg')
      ..writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xE0]);
    addTearDown(proof.deleteSync);
    final mine = Live(merchant.balances.watchTopUps(owner: toko));
    await mine.settle();
    final before = (await merchant.balances.watch(toko).first).amount;
    final id = const Uuid().v4();
    Future<void> ask(Phone who) =>
        who.balances.requestTopUp(id, owner: toko, amount: 50000, proof: proof);
    await expectLater(ask(rival), throwsA(isA<AppException>()));
    await ask(merchant);
    await ask(merchant); // sent again after a lost answer
    await mine.until((all) => all.any((t) => t.id == id), 'asked');
    expect(await rival.balances.topUpProof(toko), isNull);
    expect(await admin.balances.topUpProof(toko), hasLength(4));
    final waiting = mine.latest!.singleWhere((t) => t.id == id);
    await admin.balances.confirmTopUp(waiting, reference: 'UJI-TOKO-$_run');
    await mine.until(
      (all) => all.any((t) => t.id == id && t.settledAt != null),
      'told that it was added',
    );
    expect(await admin.balances.topUpProof(toko), isNull);
    expect((await merchant.balances.watch(toko).first).amount, before + 50000);
    // As it was, for the tests after this one.
    await admin.balances.record(
      const Uuid().v4(),
      owner: toko,
      kind: BalanceKind.payout,
      amount: 50000,
      reference: 'UJI-TOKO2-$_run',
    );
    expect(mine.errors, isEmpty);
    await mine.cancel();
  });

  test('a courier withdraws: asked once, transferred or rejected', () async {
    final BalanceOwner kurir = (driverId: courier.uid, partnerId: null);
    await admin.balances.record(
      const Uuid().v4(),
      owner: kurir,
      kind: BalanceKind.topUp,
      amount: 60000,
      reference: 'UJI-TARIK-$_run',
    );
    final balance = Live(courier.balances.watch(kurir));
    final mine = Live(courier.balances.watchWithdrawals(owner: kurir));
    final queue = Live(
      admin.balances.watchWithdrawals(
        statuses: const [WithdrawalStatus.pending, WithdrawalStatus.approved],
      ),
    );
    await Future.wait([
      for (final live in [balance, mine, queue]) live.settle(),
    ]);
    final start = balance.latest!.amount;

    Future<void> ask(String id) => courier.balances.requestWithdrawal(
      id,
      amount: 50000,
      bank: 'BCA',
      accountNumber: '1234567890',
      accountOwner: 'Kurir Uji',
    );
    Withdrawal own(String id) => mine.latest!.singleWhere((w) => w.id == id);

    final paid = const Uuid().v4();
    await ask(paid);
    await ask(paid); // sent again after a lost answer
    await expectLater(ask(const Uuid().v4()), fails('withdrawal_pending'));
    await queue.until((all) => all.any((w) => w.id == paid), 'in the queue');
    expect(
      queue.latest!.singleWhere((w) => w.id == paid).accountNumber,
      '1234567890',
    );
    expect(await rival.balances.watchWithdrawals().first, isEmpty);
    await expectLater(
      courier.balances.completeWithdrawal(paid, reference: 'X'),
      fails('not_admin'),
    );
    await balance.until((b) => b.amount == start - 50000, 'taken, once');
    await admin.balances.approveWithdrawal(paid);
    await mine.until(
      (all) => all.any((w) => w.status == WithdrawalStatus.approved),
      'approved',
    );
    await admin.balances.completeWithdrawal(paid, reference: 'UJI-TF-$_run');
    await mine.until(
      (all) => all.any((w) => w.id == paid && !w.seen && w.settledAt != null),
      'told that it was transferred',
    );
    expect(own(paid).status, WithdrawalStatus.paid);
    expect(own(paid).reference, 'UJI-TF-$_run');
    await queue.until((all) => all.every((w) => w.id != paid), 'out of it');
    await courier.balances.markWithdrawalSeen(paid);
    await mine.until((all) => all.any((w) => w.id == paid && w.seen), 'read');

    final rejected = const Uuid().v4();
    await admin.balances.record(
      const Uuid().v4(),
      owner: kurir,
      kind: BalanceKind.topUp,
      amount: 50000,
      reference: 'UJI-TARIK2-$_run',
    );
    await ask(rejected);
    await admin.balances.approveWithdrawal(rejected);
    await admin.balances.rejectWithdrawal(rejected, reason: 'Nomor salah');
    await mine.until(
      (all) => all.any((w) => w.id == rejected && w.reason == 'Nomor salah'),
      'told why not',
    );
    await balance.until((b) => b.amount == start, 'the money is back');

    // A shop, from its own balance.
    final BalanceOwner toko = (driverId: null, partnerId: shop.id);
    await admin.balances.record(
      const Uuid().v4(),
      owner: toko,
      kind: BalanceKind.correction,
      amount: 20000,
      note: 'Uji',
    );
    final shops = Live(merchant.balances.watchWithdrawals(owner: toko));
    await shops.settle();
    final ofShop = const Uuid().v4();
    await merchant.balances.requestWithdrawal(
      ofShop,
      amount: 20000,
      bank: 'BRI',
      accountNumber: '1234567890',
      accountOwner: 'Toko Uji',
      partnerId: shop.id,
    );
    await admin.balances.approveWithdrawal(ofShop);
    await admin.balances.completeWithdrawal(ofShop, reference: 'UJI-TK-$_run');
    await shops.until(
      (all) =>
          all.any((w) => w.id == ofShop && w.status == WithdrawalStatus.paid),
      'the shop is told',
    );
    await merchant.balances.markWithdrawalSeen(ofShop);
    await shops.until(
      (all) => all.any((w) => w.id == ofShop && w.seen),
      'read',
    );
    await shops.cancel();
    for (final live in [balance, mine, queue]) {
      expect(live.errors, isEmpty);
      await live.cancel();
    }
  });

  test('a customer cancels until the merchant accepts', () async {
    final accepted = await place(1);
    await merchant.orders.acceptOrder(accepted.id);
    await expectLater(
      consumer.orders.cancelMyOrder(accepted.id),
      fails('order_not_available'),
    );
    await expectLater(
      merchant.orders.markDelivered(accepted.id),
      fails('order_not_available'), // only a kurir delivers
    );
    await merchant.orders.cancelOrder(accepted.id);

    final order = await place(1);
    final shop = Live(merchant.orders.readOrderDetailStream(order.id));
    await shop.settle();
    final canceled = await consumer.orders.cancelMyOrder(order.id);
    expect(canceled.status, OrderStatus.canceled);
    expect(canceled.cancelReason, 'Dibatalkan oleh pemesan');
    await shop.until((o) => o.status == OrderStatus.canceled, 'shop sees it');
    await shop.cancel();
  });

  test('a courier can leave and reopen the pool at once', () async {
    await Live(courier.orders.readDriverPoolStream()).cancel();
    final first = Live(courier.orders.readDriverPoolStream());
    await first.settle();
    await first.cancel();
    final pool = Live(courier.orders.readDriverPoolStream());
    await pool.settle();
    final order = await place(1);
    await merchant.orders.acceptOrder(order.id);
    await pool.until((o) => o.any((e) => e.id == order.id), 'order in pool');
    await merchant.orders.cancelOrder(order.id, 'Habis');
    await pool.until((o) => o.every((e) => e.id != order.id), 'canceled');
    await pool.cancel();
  });

  test('a lost connection catches up', () async {
    final pool = Live(courier.orders.readDriverPoolStream());
    final mine = Live(
      consumer.orders.readOrdersStream(
        GetOrdersRequest(userApp: consumer.users.signedUserOrNull),
      ),
    );
    await Future.wait([pool.settle(), mine.settle()]);
    // The courier drives out of coverage; the consumer puts the app in the background.
    await network.cut();
    await consumer.client.realtime.disconnect();
    final order = await place(1);
    await merchant.orders.acceptOrder(order.id);
    await network.restore();
    // What supabase_flutter does when the app comes back.
    // ignore: invalid_use_of_internal_member
    await consumer.client.realtime.connect();
    for (final channel in consumer.client.realtime.channels) {
      // ignore: invalid_use_of_internal_member
      channel.forceRejoin();
    }
    await pool.until((o) => o.any((e) => e.id == order.id), 'missed order');
    await mine.until(
      (o) => o.any((e) => e.id == order.id && e.confirmedAt != null),
      'missed acceptance',
    );
    await merchant.orders.cancelOrder(order.id);
    await pool.until((o) => o.every((e) => e.id != order.id), 'live again');
    await pool.cancel();
    await mine.cancel();
  });

  test('signing out ends live data and forgets the user', () async {
    final live = Live(courier2.orders.readDriverPoolStream());
    await live.settle();
    await courier2.users.signOut();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(live.done, isTrue);
    expect(courier2.users.session.status, SessionStatus.guest);
    expect(courier2.local.user, isNull);
    await expectLater(
      courier2.orders.claimOrder(const Uuid().v4()),
      throwsA(isA<AppException>()),
    );

    // Live data works again as a guest, without the old login.
    final products = Live(
      courier2.products.readProductsStream(
        GetProductRequest(partnerId: shop.id),
      ),
    );
    await products.settle();
    expect(courier2.client.realtime.accessToken, isNull);
    await merchant.products.updateProduct(rice.copyWith(price: 16000));
    await products.until((p) => p.single.price == 16000, 'guest sees change');
    await merchant.products.updateProduct(rice);
    await products.cancel();
  });

  test('only a verified email may register', () async {
    final email = 'uji$_run@example.com';
    final stranger = Phone('unverified', '', email: email);
    addTearDown(stranger.close);
    await stranger.signIn();
    await expectLater(
      stranger.users.register(name: 'Uji'),
      fails('contact_not_verified'),
    );

    final phone = Phone('email', '', email: email, verified: true);
    addTearDown(phone.close);
    expect((await phone.signIn()).status, SessionStatus.register);
    final user = await phone.users.register(name: 'Uji');
    expect(user.phone, isEmpty);
    expect(phone.users.session.status, SessionStatus.signedIn);

    // Like a Google login that confirmed no number.
    PostOrderRequest order() => PostOrderRequest(order: cart(1));
    await expectLater(
      phone.orders.createOrder(order()),
      fails('phone_not_verified'),
    );
    // With the number of the SIM, confirmed at registration, it orders without a code …
    await phone.users.register(name: 'Uji', phone: '+62818$_run');
    final confirmed = await phone.orders.createOrder(order());
    expect(confirmed.orderBy.phone, '+62818$_run');

    // … and a verified number replaces it.
    phone.login.phoneNumber = '+62819$_run';
    await phone.users.reload();
    expect(phone.users.signedUserOrNull?.phone, '+62819$_run');
    final placed = await phone.orders.createOrder(order());
    expect(placed.orderBy.phone, '+62819$_run');
    await phone.users.deleteAccount(); // or the next test finds their order
  });

  test('deleting the account of a decided kurir deletes their KTP', () async {
    final phone = Phone('leaver', '818');
    addTearDown(phone.close);
    await phone.signUp('Pamit');
    final file = File('${Directory.systemTemp.path}/mapalus-leaver-$_run.jpg')
      ..writeAsBytesSync([0xFF, 0xD8, 0xFF, 1]);
    addTearDown(file.deleteSync);
    await phone.drivers.register(
      Driver(
        id: phone.uid,
        name: 'Pamit',
        phone: phone.login.phoneNumber!,
        createdAt: DateTime.now(),
      ),
      {for (final photo in IdPhoto.values) photo: file},
    );
    await admin.drivers.setStatus(phone.uid, DriverStatus.suspended);
    expect(await admin.drivers.idPhoto(phone.uid, IdPhoto.ktp), isNotNull);
    await phone.users.deleteAccount();
    for (final photo in IdPhoto.values) {
      expect(await admin.drivers.idPhoto(phone.uid, photo), isNull);
    }
  });

  test('deleting an account needs a fresh login and no open order', () async {
    consumer.login.signedInAt = DateTime.now().subtract(
      const Duration(hours: 1),
    );
    await expectLater(consumer.users.deleteAccount(), fails('login_again'));
    consumer.login.signedInAt = DateTime.now();
    final open = await place(1);
    final unanswered = await place(1);
    await merchant.orders.acceptOrder(open.id);
    await expectLater(consumer.users.deleteAccount(), fails('active_order'));
    expect(consumer.login.deleted, isFalse);
    await merchant.orders.cancelOrder(open.id);
    await consumer.users.deleteAccount();
    expect(consumer.login.deleted, isTrue);
    final old = await merchant.orders.readOrders(
      GetOrdersRequest(partnerId: shop.id),
    );
    expect(old.map((o) => o.orderBy.name).toSet(), {''});
    expect(
      old.singleWhere((o) => o.id == unanswered.id).status,
      OrderStatus.canceled,
    );
  });
}
