import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppRepo {
  AppRepo(this._db, {required ScopedLogger logger}) : _log = logger;

  final SupabaseService _db;
  final ScopedLogger _log;

  static const String adminPhone = '+62 881-0800-88816';
  static final Uri contactUrl = Uri.https(
    'wa.me',
    adminPhone.replaceAll(RegExp(r'\D'), ''),
  );

  // Mapalus still has to be added to both pages. See README, "Privacy policy and terms".
  static final Uri termsUrl = Uri.https('activid.id', '/terms');
  static final Uri privacyUrl = Uri.https('activid.id', '/privacy');

  Future<List<DeliveryTime>> getDeliveryTimes() async =>
      (await getDeliveryTimeConfig()).toDeliveryTimes();

  /// Admin: the *config-level* slot shape (per-slot `enabled`/discount/window),
  /// distinct from [getDeliveryTimes] which collapses config into runtime
  /// [DeliveryTime]s. The console edits this; falls back to defaults when it is
  /// missing or unparseable. Throws when it cannot be read: saving the defaults
  /// after a lost connection would wipe the real settings.
  Future<DeliveryTimeConfig> getDeliveryTimeConfig() async {
    final value = await _db.config('delivery_time');
    try {
      return DeliveryTimeConfig.fromJson(value! as Map<String, dynamic>);
    } catch (e, st) {
      _log.error(
        'getDeliveryTimeConfig',
        detail: 'missing or unparseable — falling back to defaults',
        error: e,
        stackTrace: st,
      );
      return DeliveryTimeConfig.fallback();
    }
  }

  /// Admin kill-switch: flip one slot's *Aktif* flag and persist.
  Future<DeliveryTimeConfig> setSlotEnabled(
    DeliveryTimeName name,
    bool enabled,
  ) async {
    final next = (await getDeliveryTimeConfig()).withSlotEnabled(name, enabled);
    await _db.setConfig('delivery_time', next.toJson());
    _log.info('setSlotEnabled', '${name.name} -> $enabled');
    return next;
  }

  /// True when it cannot be checked: a failed check must not lock people out.
  Future<bool> checkIfLatestVersion(bool isMapalus) async {
    final packageInfo = await PackageInfo.fromPlatform();
    try {
      final value = await _db.config(
        isMapalus ? 'version_mapalus' : 'version_partner',
      );
      if (value == null) return true;
      final remote = Version.fromMap(value as Map<String, dynamic>);
      final local = Version.fromList(packageInfo.version.split('.'));
      _log.info('checkIfLatestVersion', 'local $local remote $remote');
      return !(remote > local);
    } catch (e, st) {
      _log.error('checkIfLatestVersion', error: e, stackTrace: st);
      return true;
    }
  }

  Future<String> getCurrentVersion() async {
    final PackageInfo packageInfo = await PackageInfo.fromPlatform();
    return 'v${packageInfo.version}';
  }

  /// The service fee and the commission. Nothing is charged while they are missing.
  Future<BalanceSettings> getBalanceSettings() async {
    final value = await _db.config('balance');
    if (value == null) return const BalanceSettings();
    return BalanceSettings.fromJson(value as Map<String, dynamic>);
  }

  Future<void> setBalanceSettings(BalanceSettings settings) =>
      _db.setConfig('balance', settings.toJson());

  /// Ongkir settings, or null while the admin has not set them (nobody can order then).
  Future<DeliveryModifiers?> getDeliveryModifiers() async {
    final value = await _db.config('delivery_fee');
    if (value == null) return null;
    return DeliveryModifiers.fromJson(value as Map<String, dynamic>);
  }
}
