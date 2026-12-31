import 'dart:convert';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/logging_service.dart';

/// Bad implementation, because of the limited time span
/// the author just choose to using the coupling implementation
/// to save time but sacrifice good practices
class LocalStorageService {
  final ScopedLogger _log;

  LocalStorageService({required ScopedLogger logger}) : _log = logger;

  final _boxProductOrders = Hive.box<String>(HiveKeys.boxProductOrders);
  final _boxNote = Hive.box<String>(HiveKeys.boxNote);
  final _boxUser = Hive.box<String>(HiveKeys.boxUserApp);
  final _boxPartner = Hive.box<String>(HiveKeys.boxPartner);
  final _boxTheme = Hive.box<String>(HiveKeys.boxTheme);
  final _boxSentCodes = Hive.box<String>(HiveKeys.boxSentCodes);

  String _safeEncode(dynamic object) {
    return jsonEncode(
      object,
      toEncodable: (dynamic item) {
        if (item is DateTime) return item.toIso8601String();
        return item;
      },
    );
  }

  Future<void> saveProductOrders(List<ProductOrder> productOrders) async {
    final listMap = productOrders
        .map<Map<String, dynamic>>((e) => e.toJson())
        .toList();

    _log.info('saveProductOrders', 'count=${listMap.length}');
    await _boxProductOrders.put(HiveKeys.productOrders, _safeEncode(listMap));
  }

  Future<List<ProductOrder>> readProductOrders() async {
    final String? jsonString = _boxProductOrders.get(HiveKeys.productOrders);
    if (jsonString == null) {
      return [];
    }
    _log.debug('readProductOrders', 'count=${jsonString.length}chars');
    final List<ProductOrder> po = (jsonDecode(jsonString) as List<dynamic>)
        .map((e) => ProductOrder.fromJson(e as Map<String, dynamic>))
        .toList();
    return po;
  }

  Future<void> updateProductOrders(List<ProductOrder> productOrders) async {
    // await productOrdersBox.clear();
    await saveProductOrders(productOrders);
  }

  void deleteNote() async {
    await _boxNote.clear();
  }

  void deleteProductOrders() async {
    await _boxProductOrders.clear();
  }

  String readNote() {
    final String note = _boxNote.get(HiveKeys.note) ?? '';
    return note;
  }

  void saveNote(String note) async {
    await _boxNote.put(HiveKeys.note, note);
  }

  UserApp? readUser() {
    final String? jsonString = _boxUser.get(HiveKeys.userApp);
    if (jsonString == null) return null;
    try {
      return UserApp.fromJson(jsonDecode(jsonString) as Map<String, dynamic>);
    } catch (e, st) {
      // Saved by an older app version; the next sign-in saves it again.
      _log.error('readUser', error: e, stackTrace: st);
      return null;
    }
  }

  void saveUser(UserApp user) async {
    await _boxUser.put(HiveKeys.userApp, _safeEncode(user.toJson()));
  }

  Future<void> deleteUser() async {
    await _boxUser.clear();
  }

  Partner? readPartner() {
    final String? jsonString = _boxPartner.get(HiveKeys.partner);
    if (jsonString == null) return null;
    return Partner.fromJson(jsonDecode(jsonString) as Map<String, dynamic>);
  }

  void savePartner(Partner partner) async {
    await _boxPartner.put(HiveKeys.partner, _safeEncode(partner.toJson()));
  }

  Future<void> deletePartner() async {
    await _boxPartner.clear();
  }

  /// Belongs to the phone, not to an account, so it has its own box: signing out clears the others.
  ThemeMode readThemeMode() =>
      ThemeMode.values.asNameMap()[_boxTheme.get(HiveKeys.themeMode)] ??
      ThemeMode.system;

  Future<void> saveThemeMode(ThemeMode mode) =>
      _boxTheme.put(HiveKeys.themeMode, mode.name);

  /// When this phone asked for an SMS code. In its own box for the same reason: signing out must not
  /// clear it.
  List<DateTime> readSentCodes() => [
    for (final at in _boxSentCodes.values) DateTime.parse(at),
  ];

  Future<void> saveSentCodes(List<DateTime> times) async {
    await _boxSentCodes.clear();
    await _boxSentCodes.addAll([for (final at in times) at.toIso8601String()]);
  }
}

class HiveKeys {
  static const String boxProductOrders = "box_product_orders";
  static const String boxNote = "box_note";
  static const String boxUserApp = "box_user_app";
  static const String boxPartner = "box_partner";
  static const String boxTheme = "box_theme";
  static const String boxSentCodes = "box_sent_codes";

  static const String productOrders = "product_orders";
  static const String note = "note";
  static const String userApp = "user_app";
  static const String partner = "partner";
  static const String themeMode = "theme_mode";
}

class HiveService {
  Future<void> init() async {
    await Hive.initFlutter('cache');
    await Hive.openBox<String>(HiveKeys.boxProductOrders);
    await Hive.openBox<String>(HiveKeys.boxNote);
    await Hive.openBox<String>(HiveKeys.boxUserApp);
    await Hive.openBox<String>(HiveKeys.boxPartner);
    await Hive.openBox<String>(HiveKeys.boxTheme);
    await Hive.openBox<String>(HiveKeys.boxSentCodes);
  }

  Future<void> close() async {
    await Hive.close();
  }
}
