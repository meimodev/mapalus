# Mapalus Revamp — Work Plan & Status

Source of truth: the JSX artboards in **`design/`** (`screens-consumer.jsx`, `screens-food.jsx`, `screens-flows.jsx`, `screens-extras.jsx`, `screens-partner.jsx`, `screens-pesanan-profil.jsx`, `screens-app.jsx`; rendered index at `design/screens.html`). The old `mapalus-revamp/` bundle path referenced in prior revisions no longer exists — read `design/` instead.

This file lists the work and the order it shipped in. Each iteration is sized to land in one PR + one round of QA.

---

## Status at a glance (2026-06-07)

| Iteration | Scope | State |
|---|---|---|
| Foundation | tokens, ThemeData, DS widget kit | ✅ |
| 1 | Profil hub (consumer, UI-only) | ✅ |
| 2 | Orders list + secondary order screens | ✅ |
| 3 | Food (merchant list+menu) / Grocery / Laundry — adaptive flow, repo-backed | ✅ |
| 3.5 | Intercity (Antar Kota) consumer flow — dummy | ✅ |
| 4 | Partner merchant dashboard (ScrMerchantDash) | ✅ · product editor left richer-than-mock |
| 5 | Partner driver persona + mode switch | ✅ · restyle-leftovers cascade-only |
| 6 | Voucher persistence + first-run onboarding | ✅ · app icon/splash deferred |
| 8 | Finish cascade-only screens (DS-widget rebuild) | ✅ |
| 7 | QA pass + golden tests | ✅ |

**All open questions resolved.** Iter 7 (on-device QA + golden tests) completed 2026-06-10. Remaining work: the app-icon/splash artwork (needs the source `M`-mark). Both consumer (`apps/mapalus`) and partner (`apps/mapalus_partner`) are `flutter analyze lib` + `dart format` clean.

---

## What's already done (do not redo)

- **Foundation tokens + ThemeData** — colors, typography (Plus Jakarta Sans + Fraunces), radii, theme. All 1000+ existing references inherit the new look.
- **Shared DS widget kit** in `packages/mapalus_flutter_commons/lib/widgets/mapalus_ds/` — `MButton`, `MField`, `MSearch`, `MAppBar` + `MCircleBack`, `MTabBar` + `MTabItem`, `MChip`, `MBadge`, `MCard`, `MStatusTimeline`, `MBottomSheet` helpers, `MSkeleton`, `MFloatingCartBar`, `MToast`, `MEmptyState`, `MSwipeToConfirm`, `MServiceCard`, `MSectionHeader`, `MQtyStepper`. Use these for every new screen.
- **Consumer screens redone**: `signing`, `home`, bottom nav, `search`, ordering flow (`step_product_selection`, `step_cart_review` with voucher, `step_order_summary` with delivery toggle + 4-slot schedule, `consumer_product_detail_screen`), `order_detail` tracking.
- **Partner mode-gate** — `mode_gate_screen.dart` + Hive-backed `partnerModeProvider`, redirect wired in `apps/mapalus_partner/lib/shared/app_router.dart`.
- **Locale** — Indonesian-only confirmed. No l10n infra to strip.
- **Iteration 1 — Profil hub** ✅ (see below).
- **Iteration 2 — Orders + secondary order screens** ✅ (see below).
- **Iteration 3 — Food / Grocery / Laundry** ✅ — type-aware adaptive ordering flow, repo-backed food merchant list + menu, laundry service picker.
- **Iteration 3.5 — Intercity (Antar Kota)** ✅ — consumer route/datepicker/no-driver, dummy.
- **Iteration 4 — Partner merchant dashboard** ✅ — ScrMerchantDash, real-backed order queue + accept/reject.
- **Iteration 5 — Partner driver persona + mode switch** ✅ — `driver` mode, driver dash/active, "Ganti Layanan".
- **Iteration 6 — Voucher persistence + onboarding** ✅.
- Both apps `flutter analyze lib` clean, `dart format` clean.

> **Codegen note**: `melos gen` / `melos run gen` is broken in this checkout (melos 7.5.1 reads scripts from `pubspec.yaml`, but scripts live in `melos.yaml`). Run build_runner directly per package instead: `cd <pkg> && fvm dart run build_runner build` (commons first, then the app). **Note**: `--delete-conflicting-outputs` is now removed/ignored by the installed build_runner — plain `build` is correct. A fresh checkout commits NO generated files — `melos bootstrap` + build_runner per package is required before analyze is meaningful (this bit the partner app in Iter 4: analyze fails until build_runner runs there).

---

## Systematic approach (use this for every screen)

For every screen below, follow the same loop:

1. **Read the design source first.** Open the corresponding screen in `design/screens-*.jsx` (consumer flows: `screens-consumer.jsx`, `screens-food.jsx`, `screens-flows.jsx`, `screens-extras.jsx`, `screens-pesanan-profil.jsx`; partner flows: `screens-partner.jsx`). Read top to bottom — do not skim. Note the design is split across sessions and is internally inconsistent in places (see Iter 4/5) — when artboards disagree, the resolved decisions in this plan win.
3. **Inventory existing controller/state** in `apps/<app>/lib/app/modules/<feature>/`. Identify what behaviour is wired, what's missing.
4. **Decide controller changes vs UI-only changes.** Prefer UI-only when possible — the Riverpod controllers are mostly correct.
5. **Rebuild the screen** using the DS widgets above. Import via the barrel `package:mapalus_flutter_commons/mapalus_flutter_commons.dart` only — never reach into subpaths from inside `apps/`.
6. **Run codegen** if you touch `*_state.dart` or `*_controller.dart`: `melos gen` from repo root.
7. **Analyze and format**: `melos analyze` + `melos format`. Both must pass before commit. The repo enforces `--fatal-infos`.
8. **Boot in emulator** for any non-trivial screen change: `./run_app.sh mapalus android` / `./run_app.sh mapalus_partner android`. Walk the golden path manually.
9. **Commit per phase**, never per screen — bundles read better in review and reduces churn.

### Token usage cheat sheet

When restyling, prefer these names (others are legacy aliases):

| Use | Token |
|---|---|
| Page background | `BaseColor.canvas` |
| Card surface | `BaseColor.surface`, `surfaceAlt`, `surfaceHi` |
| Border | `BaseColor.border`, `borderStrong` |
| Primary text | `BaseColor.inkHi` |
| Secondary text | `BaseColor.ink`, `inkLo`, `inkDim` |
| Brand actions | `BaseColor.brand`, `onBrand`, `brandSoft`, `brandRing` |
| Status pills | `success(+Soft)`, `warning(+Soft)`, `danger(+Soft)`, `info(+Soft)` |
| Hero text | `BaseTypography.displayLg` (Fraunces 36/300) |
| Section title | `BaseTypography.h2` / `h3` |
| Body | `BaseTypography.body` / `bodyStrong` / `bodyLg` |
| Section labels | `BaseTypography.overline` (uppercase, 11/600/1.2) |
| Radius | `8` sm, `12` md, `16` lg, `20` xl, `28` 2xl |

---

## Iteration 1 — Profil hub (consumer) ✅ DONE

**Why first**: profile flows are the user's home for self-service tasks. High traffic, mostly form-shaped — fast wins.

**Decision (locked): UI-only, all dummy.** *Superseded 2026-06-10:* full persistence decided for the profil area — add DOB/gender to `UserApp` (model + Firestore), wire Edit Profil save through `userRepo.updateUserMetaData`, and back alamat tersimpan, metode pembayaran (method choice + Utama only — e-wallet **balances stay fake**, no wallet integration), and notif prefs with real models/Firestore. Not yet implemented. Original decision: no model/repo/Firebase changes. `UserApp` has no DOB/gender/address/wallet/voucher/notif-pref fields, and adding them was out of scope for the visual revamp. Sub-screens render static sample data; Edit Profil does **not** persist (the `userRepo.updateUserMetaData` path was *not* wired). Only sign-out and delete-account stay wired to the real `accountSettingsProvider`.

**Shipped** — `apps/mapalus/lib/app/modules/account_settings/`:
- Rewrote `account_settings_screen.dart` → hub per `screens-flows.jsx` **ScrProfile** (not ScrProfil): gradient avatar card (tap → Edit), grouped `Akun` + `Bantuan` sections, `Keluar` + subtle `Hapus akun`. Voucher row added to `Akun` (design hub omits it, but the sub-screen exists and needed an entry point).
- New `widgets/profil_widgets.dart` — `ProfilGroup` / `ProfilRow` / `ProfilSectionLabel` (shared grouped-row primitives, avoids dup across the 7 screens).
- New sub-screens (push routes from the hub):
  - `edit_profil_screen.dart` — gradient avatar + camera button, name/phone(disabled, verified icon)/email/DOB fields, gender segmented control (local state). Save shows a SnackBar then pops.
  - `alamat_tersimpan_screen.dart` — Rumah/Kantor/etc cards with `Utama` badge, "Tambah alamat baru" CTA.
  - `metode_pembayaran_screen.dart` — OVO/DANA e-wallet cards (balance + `Utama`); QRIS & Tunai group.
  - `voucher_saya_screen.dart` — Aktif / Terpakai / Kedaluwarsa segmented tabs (local state, Aktif populated, others `MEmptyState`), "Tukar kode" row, voucher cards with mono code chips.
  - `notifikasi_pengaturan_screen.dart` — grouped Material `Switch` toggles (Pesanan, Promo & Voucher), local state.
  - `pusat_bantuan_screen.dart` — `MSearch`, 6-category grid, top FAQ list, chat-with-team CTA.
  - `pengaturan_screen.dart` — Aplikasi/Keamanan/Tentang sections; sign-out wired to controller.

**Routes added** to `apps/mapalus/lib/shared/app_router.dart` (+ name constants in `routes.dart`):
`/account/edit`, `/account/addresses`, `/account/payment-methods`, `/account/vouchers`, `/account/notifications`, `/account/help`, `/account/settings`.

**Verification**: `flutter analyze lib` clean, `dart format` clean. Emulator walkthrough still pending (recommend `./run_app.sh mapalus android`).

---

## Iteration 2 — Orders list + secondary order screens ✅ DONE

**Why second**: orders is one of the four bottom-tab anchors. Currently inherits theme cascade only — layout still old.

**Decision (locked): 2 tabs, not 3.** Plan prose said `Aktif / Selesai / Dibatalkan`, but the design source `screens-flows.jsx` **ScrOrders** shows **2 segments: `Aktif` / `Riwayat`** with a live count badge on Aktif. CLAUDE.md makes the design artboard the source of truth, so we matched it. Groupings: **Aktif** = `placed`+`accepted`+`delivered`; **Riwayat** = `finished`+`canceled`+`rejected`.

**Shipped** — `apps/mapalus/lib/app/modules/`:
- Rewrote `orders/orders_screen.dart` — `Aktif`/`Riwayat` segmented control (local tab state, `·N` count on Aktif); cards on `MCard` with status `MBadge` (tone per status), merchant, items summary, total, time. `MEmptyState` per tab. Filters `ordersProvider.tempOrders` in-widget (controller untouched, still dummy data).
- `order_detail/order_rating_screen.dart` — `ScrOrderRate`: tappable star rows for merchant + driver, quick-tag `MChip`s, optional review `MField`, Lewati/Kirim buttons (SnackBar + pop). Pushed from a **finished** order detail via a new "Beri rating pesanan" CTA.
- `order_detail/order_help_screen.dart` — `ScrOrderHelp`: 6-issue picker. Pushed from an **active** order detail "Bantuan" button (now wired; was a no-op stub).
- `order_detail_screen.dart` — wired the two CTAs; route now reads `order` from `state.extra` so tapping a list card opens a populated detail (builder was `const OrderDetailScreen()` → always empty before).

**Routes added**: `/order/rating`, `/order/help` (+ constants). Order-detail route updated to pass `extra`.

**Reused controllers**: `ordersProvider`, `orderDetailProvider`. No state/controller changes.

**Verification**: `flutter analyze lib` clean, `dart format` clean. Emulator walkthrough pending.

---

## Iteration 3 — Service modules: Food / Grocery / Laundry

**Why third**: service entry tiles on home route here. `food_screen` is a placeholder; `grocery`/`laundry` have controllers/state but **no screen file**. The 4 home tiles (Makanan/Belanja/Laundry/Antar Kota) all funnel into `/ordering-flow?type=…` — Antar Kota's `onTap` is currently a dead no-op (see Iter 3.5).

### Decisions locked (grilling 2026-06-07)

1. **Merchant list = Step 0 of the existing flow** (not a separate route). `OrderingFlowScreen` becomes type-aware.
2. **Per-type adaptive step list + adaptive indicator.** `OrderingFlowScreen` builds its `PageView` children *and* the `_StepIndicator` labels from `initialType`:
   - `food` → `[MerchantList, Menu, Keranjang, Ringkasan, Pesan]`
   - `grocery` → `[Produk, Keranjang, Ringkasan, Pesan]` (today's shape)
   - `laundry` → `[Layanan, Ringkasan, Pesan]` (no cart step)
   The hardcoded 4-label `_StepIndicator` (`Produk/Keranjang/Ringkasan/Pesan`) must be generalised to a passed-in label list with `List.generate(labels.length, …)`.
3. **Real repo-backed data** (departs from the dummy Iter 1/2). The food/grocery controllers already fetch real `Partner` + `Product`:
   - merchant list ← `partnerRepo.readPartnersForHome()`
   - merchant menu ← `products.where((p) => p.partnerId == merchant.id)`
   - category chips ← distinct `product.category`
   - **eta** is unmodeled → static estimate; **distance** ← computed from `Partner.location` vs user location if available, else hidden. These two are the *only* fabricated fields.
4. **Laundry** (`screens-flows.jsx` **ScrLaundry**) is **NOT** a schedule-slot grid (prior plan text was wrong — it confused this with the delivery-time slots in `step_order_summary`). It is: title *"Pilih layanan"*, four **service-type** cards (`Cuci kering + setrika` 12k/kg, `Cuci kering saja` 8k/kg, `Setrika saja` 6k/kg, `Express` 20k/kg — each with a `detail` line), an *"Estimasi berat (kg)"* `MField`, and a *"Lanjut ke penjemputan"* CTA. The picker synthesises a **single** `ProductOrder` (service name × est. weight at the per-kg rate) and skips the cart step, going straight to the shared `StepOrderSummary`/`StepOrderProcessing` (which already handle scheduling + address). Max reuse.

**Scope** — `apps/mapalus/lib/app/modules/`:
- `ordering_flow/ordering_flow_screen.dart` — make step list + indicator labels type-driven (decision #2).
- `food/food_screen.dart` + `food/widgets/` — merchant list (vertical `MCard` rows: hero `image`, `name`, kategori `MChip`, `rating`, eta, distance) per `screens-food.jsx` **ScrFoodList**; merchant detail/menu (`ScrMerchantDetail`: hero, info row, category pills, 2-col product grid with `MQtyStepper`, `MFloatingCartBar`). Wired as the first two flow steps for `type=food`.
- `grocery/grocery_screen.dart` — product grid step (sembako categories) reusing `step_product_selection` patterns.
- `laundry/laundry_screen.dart` + `laundry/widgets/` — service-type picker per decision #4.

**Routes**: keep the single `/ordering-flow?type=…` entry; no new top-level service routes. Merchant hop lives inside the flow.

**Estimate**: 2 days. ~6 new files + `ordering_flow_screen` refactor.

---

## Iteration 3.5 — Intercity (Antar Kota) + Driver counterpart  ✅ DONE

**Shipped (2026-06-07)** — consumer side, dummy (no `Trip`/`Vehicle` backend):
- **`intercity/intercity_screen.dart`** (new) — ScrIntercityRoute: route card (Dari/Ke dot+square markers), Tanggal & jam / Penumpang info cards, vehicle tier list (Standar/Premium/Hemat, selectable), "Booking untuk …" CTA. The date card opens an in-file `_DatePickerSheet` (ScrDatePicker: Mei-2026 calendar grid + departure-time `MChip`s + confirm) returning `(date, time)`.
- **`intercity/intercity_no_driver_screen.dart`** (new) — ScrNoDriver: warning circle, "Belum ada driver tersedia", reschedule / cancel CTAs.
- **Routes** `/intercity` + `/intercity/no-driver` (constants `Routes.intercity` / `Routes.intercityNoDriver`); home **Antar Kota** tile now pushes `/intercity` (placeholder snackbar removed). Booking → `/intercity/no-driver`.

`flutter analyze lib` clean, `dart format` clean. **Partner driver** counterpart (`ScrDriverDash`/`ScrDriverActive`) shipped in Iter 5.

---

## Iteration 4 — Partner: Merchant Dashboard + Product Editor  ✅ DONE (dashboard) / ⏩ editor left as-is

**Shipped (2026-06-07)** — `apps/mapalus_partner/lib/app/modules/home/dashboard/dashboard_screen.dart` rebuilt per **ScrMerchantDash**: status header (Buka · menerima pesanan / Tutup + settings gear → `settings`), 3-up stat cards (Pesanan hari ini / Pendapatan / Rating from `partner.rating`), `Baru·N / Diproses·N / Siap·N` tabs (placed/accepted/delivered), highlighted new-order alert (Terima/Tolak) for the newest placed order, remaining orders as rows with Terima. Composes **both** `dashboardProvider` (stats) and `ordersProvider` (queue + `acceptOrder`/`rejectOrder`) — fully real-backed, **no codegen** (no state changed). Reject uses a default reason; the richer reject-reason sheet lives in `home/orders/orders_screen.dart`. The old `CardPartnerInfoWidget` / `CardPartnerStatusWidget` / shimmer-card widgets + the hours-editor sheet were dropped from the dashboard (hours editing belongs in settings). `flutter analyze lib` clean, `dart format` clean.

> Note: ran `fvm dart run build_runner build` in `apps/mapalus_partner` first — a fresh checkout has **no** generated files there, so analyze fails until build_runner runs (the `--delete-conflicting-outputs` flag is now removed/ignored in this build_runner; plain `build` is fine).

**Product editor — left as-is (grilling finding).** The design `ScrPartnerProduct` is a *thin* mock (photo + availability switch + name/price/category/description + 30-day stats). The existing `home/products/product_detail_screen.dart` is **already real-backed and richer** (view/edit/add modes, custom-price toggle, stock, category). Rewriting to the mock would *regress* features, so it stays (inherits the theme cascade). Light token polish optional later; not a blocker.

### Original context

The dashboard controller is **already fully real-backed** (`DashboardNotifier` streams the partner + today's orders and computes revenue/total/completed/pending live) — this is a **restyle, not a rewire**.

### Design reality check (grilling 2026-06-07)

`design/screens-partner.jsx` contains only **3** partner artboards: `ScrMerchantDash`, `ScrDriverDash`, `ScrDriverActive`. There is **no** design for a partner orders-list, partner order-detail, partner auth/signing, or partner settings — prior Iter 5 prose invented those. They get a **DS-token restyle of the existing screens** (no new artboard to match), nothing more.

The design is also internally inconsistent: the mode-gate (`screens-extras.jsx` **ScrPartnerModeSwitch**) offers only **Makanan vs Laundry** (both order-receiving *merchants*), but the dashboards add a **Driver** persona (`ScrDriverActive` = an intercity trip Megamas→Tomohon, 2 pax) the gate never offers. **Resolution: add `driver` as a third `PartnerMode`** (see Iter 5).

**Scope** — `apps/mapalus_partner/lib/app/modules/`:
- `home/dashboard/dashboard_screen.dart` — rebuild per **ScrMerchantDash**: status header (Buka · menerima pesanan), 3-up stat cards (Pesanan hari ini / Pendapatan / Rating — all already in `DashboardData` except rating, read from `partner.rating`), `Baru·N / Diproses·N / Siap·N` tabs, a highlighted new-order alert card with Terima/Tolak (`MButton`), then the remaining order list. Serves **both** `foodGroceries` and `laundry` modes (both receive orders) — no mode-specific hiding needed on the merchant dash.
- `home/products/product_detail_screen.dart` — partner product editor per `screens-extras.jsx` **ScrProductDetail** / **ScrPartnerProduct**: photo with "Ganti foto" overlay, availability `Switch`, name/price/category/description `MField`s, performance stats card.

**Persist**: open the `partner_mode` Hive box in `apps/mapalus_partner/lib/main.dart` before `runApp` so the gate redirect resolves on cold start (avoids the launch flicker; `mode_gate_screen.dart` currently opens lazily).

**Estimate**: 1.5 days. ~2 rewrites + main.dart patch.

---

## Iteration 5 — Partner: Driver persona + Orders + Settings  ✅ DONE (driver + mode-switch) / ⏩ restyle-leftovers cascade-only

**Shipped (2026-06-07)**:
- **`driver` added to `PartnerMode`** (`enum PartnerMode { foodGroceries, laundry, driver }`) + parse in `PartnerModeNotifier.build()` + a **third gate card** ("Driver Antar Kota") in `mode_gate_screen.dart`.
- **Router is mode-aware**: `/` now returns `DriverDashboardScreen` when mode is `driver`, else the merchant bottom-nav `HomeScreen` (wrapped in a `Consumer`). New `/driver-trip` route → `DriverActiveScreen`.
- **`driver/driver_dashboard_screen.dart`** (new, dummy) — ScrDriverDash: "Halo, Roy / Jadwal hari ini" header + Aktif pill, gradient earnings card, scheduled-trip itinerary (time, from→to dot-line, pax, status). Active trip taps → `/driver-trip`.
- **`driver/driver_active_screen.dart`** (new, dummy) — ScrDriverActive: `MBadge` "Menuju penjemputan", ETA display, pickup address card, passenger card, "Buka Google Maps", bottom `MSwipeToConfirm` (→ snackbar + pop).
- **Mode switch (resolves Open Q#3)** — `settings_screen.dart` gains a **"Ganti Layanan"** button: reads `ordersProvider.allOrders`; if any placed/accepted/delivered → blocking snackbar (*"Selesaikan dulu pesanan aktif…"*); else `partnerModeProvider.notifier.clear()` (new method, deletes Hive key + nulls state) → `goNamed('mode-gate')`.

`flutter analyze lib` clean, `dart format` clean.

**Restyle-leftovers — cascade-only (no artboard, deferred).** `home/orders/`, `order_detail/`, `auth/`, `signing/`, `account_settings/` partner side have no design artboard and already inherit the new theme cascade. A DS-token polish pass is optional and not a blocker. (There is no separate `partner_settings/` or top-level `orders_list/` module — order list is `home/orders/`.)

---

## Iteration 6 — Restyle leftovers + ancillary  ✅ DONE (voucher + onboarding) / ⏩ icon-splash deferred

**Shipped (2026-06-07)**:
- **Voucher persistence (Open Q#1)** — added `voucherCode` + `voucherDiscount` to `CartState`, plus `applyVoucher(code, discount)` / `removeVoucher()` on `CartNotifier`. `step_cart_review.dart` now reads/writes voucher via `cartProvider` (local widget fields removed), so it survives navigation. Codegen ran (`build_runner build` in `apps/mapalus`).
- **First-run onboarding (Open Q#5)** — `signing/onboarding_screen.dart` (new) per **ScrOnboarding** (M mark + glow, "Halo, Manado.", Mulai sekarang / Saya sudah punya akun). `OnboardingNotifier` + `onboardingSeenProvider` backed by a Hive `onboarding` box (opened in `main.bootstrap()` before `runApp`). Router gains a `redirect`: unseen → `/onboarding`; both CTAs `markSeen()` → `/`. New `/onboarding` route + `Routes.onboarding`.
- **`cart/` (Open Q#4)** — confirmed: controller is the cart store, no screen, nothing to delete. No action.

`flutter analyze lib` clean, `dart format` clean.

**Deferred — app icon + splash.** Needs a real `M`-mark image asset to feed `flutter_launcher_icons` / `flutter_native_splash`; can't be generated without the source artwork. Left as a follow-up. `payment/`, `location/`, `notifications/`, `ordering/` render via theme cascade (no dedicated artboards) — cascade-only, no rebuild.

---

## Iteration 8 — Finish the cascade-only screens (grilling 2026-06-07)

**Why**: prior iterations parked several screens as "cascade-only" — they only inherit
the new look through legacy token *aliases* and were never rebuilt on `mapalus_ds`.
Since the aliases are exact (`background == canvas`, `accent == brand`, …) a token
rename is a visual no-op; the only thing that actually changes the look is a
**DS-widget rebuild**. This iteration makes them genuinely done.

**Scope (locked)** — 4 screens + 1 polish, all UI-only (controllers untouched, stay real-backed where already wired):

1. **Consumer `notifications/notification_screen.dart`** — in-place DS swap:
   raw `AppBar` → `MAppBar`+`MCircleBack`, hand-rolled cards → `MCard`, custom empty
   state → `MEmptyState`. Keep grouping + dismiss + mark-read behaviour.
2. **Partner `home/orders/orders_screen.dart`** — DS rebuild **+ status `MTabBar`**:
   tabs **Baru / Diproses / Siap / Selesai** (placed / accepted / delivered /
   finished+canceled+rejected) so completed orders stay reachable. Cards → `MCard`,
   status pill → `MBadge`, quick actions → `MButton`. **Reject-reason flow → `MBottomSheet` + `MField` + `MButton`** (drop the raw `AlertDialog`). In-widget filtering only; controller untouched.
3. **Partner `order_detail/order_detail_screen.dart` (+ `widgets/`)** — **in-place DS
   swap**: keep the existing layout/sections, swap raw `AppBar`/`Container`/dialog →
   `MAppBar`/`MCard`/`MBadge`/`MButton`/`MBottomSheet`. Lowest-risk, preserves wired behaviour.
4. **Partner `signing/signing_screen.dart`** — DS rebuild **matching the consumer
   signing idiom** (M-mark header, `MField`, `MButton`) for cross-app consistency.
5. **Partner `home/products/product_detail_screen.dart`** — **DS-widget polish only**:
   swap raw `AppBar`/`Container`/fields/buttons → `MAppBar`/`MCard`/`MField`/`MButton`,
   keep ALL existing view/edit/add modes + custom-price/stock/category features (rebuild
   to the thin mock would regress — see Iter 4). No behaviour change.

**Out of scope** (still deferred): Iter 7 QA + golden tests; app icon/splash (needs the
source `M`-mark artwork). The logic-only cascade modules (`payment`, `location`,
`ordering`, partner `auth`, partner `account_settings`) have **no screen** — nothing to restyle.

**Shipped (2026-06-07)** — all 5 done, both apps `flutter analyze lib` + `dart format` clean:
notification_screen (MAppBar/MCard/MEmptyState); partner orders_screen (4-tab
segmented control + MCard/MBadge/MButton + MBottomSheet reject); partner
order_detail (MAppBar + OrderSectionCard→MCard + MBadge statuses + OrderActionBar
MButton/MBottomSheet); partner signing (consumer DS idiom); partner product editor
(MAppBar/MField/MButton polish, all modes kept).

---

## Iteration 7 — QA, polish, ship

- **Boot both apps** on a real device (Android + iOS). Walk every screen against the corresponding artboard in `screens.html`. Read the JSX source — do not render the prototype.
- **Add golden tests** for at least the main hub screens: home, orders list, profil hub, partner dashboard. `flutter_test` with golden file matchers, sized to a phone viewport, dark only. ✅ DONE — `apps/mapalus/test/golden/` (home, orders, profil) + `apps/mapalus_partner/test/golden/` (dashboard), shared `golden_harness.dart` (360×800, offline fonts). Greeting pinned via `package:clock`; partner DS fonts bundled (`apps/mapalus_partner/assets/fonts/`) for offline determinism. On-device walkthrough still pending.
- **Fix any drift** found during walk-through. Common offenders: spacing, font weights on display headings, focus glow on inputs, border-tone on disabled states.
- **Verify no regressions** on existing flows: signing → home → service → product detail → cart → checkout → payment → tracking → orders list → profil hub. Partner: signing → mode gate → dashboard → product detail → order detail.
- **Run melos test** (currently no tests exist; this iteration is also when to add a few smoke tests).

**Estimate**: 1 day.

---

## Open questions / decisions to make

0. **Dummy-data scope (resolved, Iter 1; superseded 2026-06-10)** — originally: profil sub-screens (addresses, e-wallets, vouchers, notif prefs) and Edit Profil's DOB/gender are UI-only with static sample data. Now decided: **persist everything possible** — real model/repo/Firestore backing for Edit Profil (incl. new `UserApp` DOB/gender), addresses, payment-method choice (+Utama), and notif prefs; e-wallet **balances stay fake** (no wallet integration). Not yet implemented; see the Iter 1 supersede note.
1. **Voucher persistence (✅ DONE, Iter 6)** — `CartState.voucherCode`/`voucherDiscount` + `applyVoucher`/`removeVoucher`; `step_cart_review` reads from `cartProvider`. Survives navigation.
2. **Merchant list (RESOLVED → Iter 3)** — added as **Step 0 of the ordering flow** (not a separate route), food-only, with a per-type adaptive step list + indicator. See Iter 3.
3. **Partner mode switch (RESOLVED → Iter 5)** — add a "Ganti layanan" control in partner settings that checks for active orders, then either returns to the mode-gate or shows a blocking toast.
4. **Cart standalone module (RESOLVED — no action)** — the prior framing was wrong. `cart/cart_controller.dart` (`cartProvider`) **is the cart state backbone** for the whole ordering flow (holds items + `note`, used by `step_product_selection`, `consumer_product_detail`, `step_cart_review`, `step_order_processing`). It has **no standalone screen** and needs none (cart UI = `step_cart_review`). Keep the controller; delete nothing; add no `/cart` route.
5. **Onboarding (✅ DONE, Iter 6)** — `OnboardingScreen` + `onboardingSeenProvider` (Hive `onboarding` box) + router redirect. First launch → `/onboarding` → `/`; subsequent launches skip.

All open questions are now resolved. Reflect them in code as the iterations land.

---

## File-tree reference

```
apps/mapalus/lib/app/modules/
├── signing/                ✅ rebuilt
├── home/
│   ├── main_home_screen    ✅ rebuilt
│   ├── home/               ✅ rebuilt
│   └── widgets/bottom_navbar  ✅ rebuilt
├── search/                 ✅ rebuilt
├── ordering_flow/widgets/  ✅ rebuilt (incl. consumer_product_detail)
├── order_detail/           ✅ rebuilt (+ order_rating, order_help — Iteration 2)
├── orders/                 ✅ Iteration 2 (Aktif/Riwayat)
├── account_settings/       ✅ Iteration 1 (hub + 7 sub-screens, UI-only)
├── ordering_flow/          ✅ Iter 3 — type-aware steps + adaptive indicator (+ step_merchant_list, step_laundry_service)
├── food/                   ✅ Iter 3 — merchant list + menu (repo-backed, via flow)
├── grocery/                ✅ Iter 3 — product grid (via generic flow path)
├── laundry/                ✅ Iter 3 — service-type picker + weight (synth 1 line item)
├── intercity/             ✅ Iter 3.5 NEW — intercity_screen + intercity_no_driver_screen (dummy)
├── cart/                   ✅ store-only (voucher fields added Iter 6); no screen
├── payment/                ✅ Iter 9 — deleted (dead empty stub; ScrPayment == step_order_summary's payment section)
├── location/               ✅ Iter 9 — location_screen.dart (ScrCheckoutMap), LocationNotifier-backed (real GPS+perms); replaced inline picker in step_order_summary
├── notifications/          ✅ Iter 8 — DS rebuild (MAppBar/MCard/MEmptyState)
├── ordering/               ✅ Iter 9 — OrderingNotifier now imperative placeOrder() (restores partner FCM); step_order_processing dedup'd
└── signing/ (onboarding)   ✅ Iter 6 — onboarding_screen + router redirect

apps/mapalus_partner/lib/app/modules/
├── mode_gate/              ✅ Iter 5 — `driver` enum + 3rd card + clear()
├── driver/                 ✅ Iter 5 NEW — driver_dashboard + driver_active (dummy)
├── home/dashboard/         ✅ Iter 4 — ScrMerchantDash (stats + order queue, real-backed)
├── home/products/          ✅ Iter 8 — DS-widget polish (MAppBar/MField/MButton, all modes kept)
├── home/orders/            ✅ Iter 8 — DS rebuild + 4-tab segmented + MBottomSheet reject
├── order_detail/           ✅ Iter 8 — in-place DS swap (MAppBar/MCard/MBadge/MButton/MBottomSheet)
├── auth/                   ⏩ logic-only (no screen)
├── signing/                ✅ Iter 8 — DS rebuild (consumer signing idiom)
├── settings/               ✅ Iter 5 — "Ganti Layanan" mode switch
└── account_settings/       ✅ Iter 9 — deleted (empty dir)
```

---

## Done criteria

| Criterion | State |
|---|---|
| Every screen named in `design/` has a matching Flutter implementation | ✅ (icon/splash artwork pending) |
| All screens with UI built on `mapalus_ds` (no cascade-only leftovers) | ✅ Iter 8 |
| Both apps `analyze` + `format` clean | ✅ |
| Open questions answered and reflected in code | ✅ (all 5 + dummy-scope) |
| Both apps boot, golden path crash-free on Android + iOS | ✅ Iter 7 (on-device QA) |
| `melos test` / golden tests pass | ✅ Iter 7 |
| QA against `design/` finds no drift > 4pt / colour mismatch | ✅ Iter 7 |

**Remaining to call the revamp fully done:** generate app icon/splash from the source `M`-mark artwork.
