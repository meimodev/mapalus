// Semi-automated smoke test for the partner store map point (ongkir origin).
// See docs/adr/0010-partner-map-point-ongkir-origin.md.
//
// HOW TO RUN (on a real device/emulator with Google Maps configured):
//   cd apps/mapalus_partner
//   fvm flutter test integration_test/partner_location_picker_test.dart -d <device>
//
// The test drives everything EXCEPT the native map gesture: when the picker
// opens it stops at humanGate() — a full-screen overlay with a "Lanjutkan"
// button — so you pan the map by hand and tap to resume. The test then taps
// "Konfirmasi lokasi" and verifies the picked coordinates were written.
//
// This is the one case that keeps the legacy faked-boundary harness (no
// Firebase/Hive/login): the GoogleMap picker is the subject, and the human gate
// (ADR-0011) is what it really needs. The settings UI, the
// controller logic, and the real GoogleMap picker are exercised for real.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_flutter_commons/testing.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:mapalus_partner/app/modules/settings/settings_screen.dart';
import 'package:mapalus_partner/app/modules/settings/shop_profile_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('partner sets store map point via picker → saved to partner', (
    tester,
  ) async {
    // A partner whose map point was never set: coords (0,0) = "Belum diatur".
    const partner = Partner(
      id: 'test-partner',
      name: 'Toko Uji',
      openHour: '08:00',
      closeHour: '22:00',
      location: Location(place: 'Jl. Uji No. 1', latitude: 0, longitude: 0),
    );

    final repo = _SpyPartnerRepo(partner);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(
            const UserApp(
              id: 'u',
              name: 'Uji',
              phone: '',
              partnerId: 'test-partner',
            ),
          ),
          kurirOrdersProvider.overrideWith((ref) => Stream.value(const [])),
          partnerRepoProvider.overrideWithValue(repo),
          partnerModeProvider.overrideWith(_FakeMode.new),
        ],
        child: ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (context, _) => MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: appDarkTheme,
            routerConfig: _router(),
          ),
        ),
      ),
    );

    // Open Settings (pushed onto a home route so go_router's pop is valid).
    await pumpUntil(tester, find.text('Buka Pengaturan'));
    await tester.tap(find.text('Buka Pengaturan'));
    await pumpUntil(tester, find.text('Titik di peta belum diatur'));
    await _tap(tester, find.text('Titik di peta belum diatur'));
    await pumpUntil(tester, find.textContaining('Belum diatur'));

    // 1. Required-on-save: saving without a point is rejected.
    await _tap(tester, find.text('Simpan perubahan'));
    await pumpUntil(
      tester,
      find.text('Atur titik lokasi toko di peta terlebih dahulu'),
    );
    expect(repo.lastUpdate, isNull, reason: 'save must be blocked at (0,0)');

    // 2. Open the picker. You PAN the map by hand during the window below; the
    // test then taps "Konfirmasi lokasi" itself (real touches don't reliably
    // register during the pump loop in this binding, so the confirm is
    // test-driven — it returns wherever you left the map centre).
    await _tap(tester, find.text('Pilih'));
    await pumpUntil(tester, find.text('Konfirmasi lokasi'));
    await humanGate(
      tester,
      'Geser peta ke titik lokasi toko, lalu tap Lanjutkan.',
    );

    // 3. Confirm the picked point and return to settings.
    await _tap(tester, find.text('Konfirmasi lokasi'));
    await pumpUntilGone(tester, find.text('Konfirmasi lokasi'));
    // Back on the profile, the point is now set.
    expect(find.textContaining('Belum diatur'), findsNothing);

    // 4. Save again — now the picked coordinates persist to the partner.
    await _tap(tester, find.text('Simpan perubahan'));
    await pumpUntil(tester, find.text('Ganti layanan')); // back on settings

    final saved = repo.lastUpdate?.partner.location;
    expect(saved, isNotNull, reason: 'save should have run with a point set');
    expect(
      saved!.latitude == 0 && saved.longitude == 0,
      isFalse,
      reason: 'picked coordinates must be non-(0,0): $saved',
    );
    // The typed address is preserved — the picker sets coordinates only.
    expect(saved.place, 'Jl. Uji No. 1');
  });
}

/// Home → Settings → Profil toko, on a poppable go_router stack.
GoRouter _router() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      name: 'home',
      builder: (context, _) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => context.push('/settings'),
            child: const Text('Buka Pengaturan'),
          ),
        ),
      ),
    ),
    GoRoute(
      path: '/settings',
      name: 'settings',
      builder: (context, _) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/shop-profile',
      name: 'shop-profile',
      builder: (context, _) => const ShopProfileScreen(),
    ),
  ],
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

/// Forces the merchant profile section to render without a real mode/Hive.
class _FakeMode extends PartnerModeNotifier {
  @override
  PartnerMode? build() => PartnerMode.foodGroceries;
}

class _SpyPartnerRepo implements PartnerRepo {
  _SpyPartnerRepo(this._partner);
  Partner _partner;
  UpdatePartnerRequest? lastUpdate;

  @override
  Future<Partner?> fetchPartner(String partnerId) async => _partner;

  @override
  Future<Partner> updatePartner(UpdatePartnerRequest req) async {
    lastUpdate = req;
    _partner = req.partner;
    return req.partner;
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
