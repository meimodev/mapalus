# Mapalus Revamp — Remaining Work Plan

Source of truth: `mapalus-revamp/project/screens.html` (extracted from the Claude Design handoff bundle). Reference files are in the chat transcripts at `mapalus-revamp/chats/chat1.md`. The companion plan that drove the foundation+key-screen work is at `~/.claude/plans/tranquil-riding-rivest.md`.

This file lists everything still pending and the order to ship it in. Each iteration is sized to land in one PR + one round of QA.

---

## What's already done (do not redo)

- **Foundation tokens + ThemeData** — colors, typography (Plus Jakarta Sans + Fraunces), radii, theme. All 1000+ existing references inherit the new look.
- **Shared DS widget kit** in `packages/mapalus_flutter_commons/lib/widgets/mapalus_ds/` — `MButton`, `MField`, `MSearch`, `MAppBar` + `MCircleBack`, `MTabBar` + `MTabItem`, `MChip`, `MBadge`, `MCard`, `MStatusTimeline`, `MBottomSheet` helpers, `MSkeleton`, `MFloatingCartBar`, `MToast`, `MEmptyState`, `MSwipeToConfirm`, `MServiceCard`, `MSectionHeader`, `MQtyStepper`. Use these for every new screen.
- **Consumer screens redone**: `signing`, `home`, bottom nav, `search`, ordering flow (`step_product_selection`, `step_cart_review` with voucher, `step_order_summary` with delivery toggle + 4-slot schedule, `consumer_product_detail_screen`), `order_detail` tracking.
- **Partner mode-gate** — `mode_gate_screen.dart` + Hive-backed `partnerModeProvider`, redirect wired in `apps/mapalus_partner/lib/shared/app_router.dart`.
- **Locale** — Indonesian-only confirmed. No l10n infra to strip.
- `melos analyze --fatal-infos` clean. `melos format` clean.

---

## Systematic approach (use this for every screen)

For every screen below, follow the same loop:

1. **Read the design source first.** Open the corresponding screen in `mapalus-revamp/project/screens-*.jsx` (consumer flows: `screens-consumer.jsx`, `screens-food.jsx`, `screens-flows.jsx`, `screens-extras.jsx`, `screens-pesanan-profil.jsx`; partner flows: `screens-partner.jsx`). Read top to bottom — do not skim.
2. **Check the chat transcript** at `mapalus-revamp/chats/chat1.md` for any iteration the user did on this screen. The chat captures *intent* the JSX alone misses (e.g. why home was simplified, why partner mode is hard-gated, why schedules are server-defined).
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

## Iteration 1 — Profil hub (consumer)

**Why first**: profile flows are the user's home for self-service tasks. High traffic, mostly form-shaped — fast wins.

**Scope** — `apps/mapalus/lib/app/modules/account_settings/`:
- Restyle `account_settings_screen.dart` — header avatar + name (display style), grouped row sections per `screens-pesanan-profil.jsx` ScrProfil.
- New sub-screens (push routes from the hub):
  - `EditProfilScreen` — avatar with camera button, name/phone (verified badge)/email/DOB fields, gender segmented control.
  - `AlamatTersimpanScreen` — labeled cards (Rumah/Kantor) with primary marker, "Tambah alamat baru" CTA.
  - `MetodePembayaranScreen` — connected e-wallets (OVO/DANA) with balance chips + primary marker; QRIS & Tunai sections.
  - `VoucherSayaScreen` — Aktif / Terpakai / Kedaluwarsa tabs, "Tukar kode" row, voucher cards with code chips.
  - `NotifikasiPengaturanScreen` — toggle list grouped (Pesanan, Promo & Voucher).
  - `PusatBantuanScreen` — search, 6 category grid, top FAQ list, chat-with-team CTA.
  - `PengaturanScreen` — Aplikasi/Keamanan/Tentang sections, sign-out at bottom.

**Routes** — add to `apps/mapalus/lib/shared/app_router.dart`:
`/account/edit`, `/account/addresses`, `/account/payment-methods`, `/account/vouchers`, `/account/notifications`, `/account/help`, `/account/settings`.

**Reuse**: `MCard`, `MField`, `MButton`, `MBadge`, `MChip`, `MSectionHeader`, `MEmptyState`. Tab variant for voucher tabs — use Material's `TabBar` with `BaseColor.brand` indicator (already in theme).

**Verification**: log in, navigate every sub-screen, verify back nav returns to hub, edit profil persists via existing `userRepo.updateUserMetaData`.

**Estimate**: 1 day. ~7 new files + 1 rewrite + router patch.

---

## Iteration 2 — Orders list + secondary order screens

**Why second**: orders is one of the four bottom-tab anchors. Currently inherits theme cascade only — layout still old.

**Scope** — `apps/mapalus/lib/app/modules/`:
- Rebuild `orders/orders_screen.dart` — Aktif / Selesai / Dibatalkan tabs (Material `TabBar`); cards built on `MCard` showing status badge (`MBadge` with the right tone), merchant name, items, total, time. Empty state via `MEmptyState`. No-driver state per design.
- Add `OrderRatingScreen` (star ratings for merchant + driver, quick-tag chips, optional review textarea) — push from completed-order detail.
- Add `OrderHelpScreen` (6 categorised issue picker — item tidak sesuai, terlambat, salah alamat, dst.) — push from active-order detail "Bantuan".
- Cancelled-detail variant — already partially covered by `order_detail_screen.dart` status branches; verify copy + neutral banner.

**Reuse existing controllers**: `ordersProvider`, `orderDetailProvider`. No state changes expected.

**Verification**: place test order, see it appear in Aktif tab, complete it, rate it, file a help issue.

**Estimate**: 1 day. ~3 new files + 1 rewrite.

---

## Iteration 3 — Service modules: Food / Grocery / Laundry

**Why third**: service entry tiles on home route here. Currently placeholders.

**Scope** — `apps/mapalus/lib/app/modules/`:
- `food/food_screen.dart` — merchant list (vertical `MCard` rows with hero image, name, kategori chip, rating, eta, distance) per `screens-food.jsx` ScrMerchantList.
- `food/widgets/merchant_detail_screen.dart` — merchant detail with hero, info row, menu sections.
- `grocery/grocery_screen.dart` — same pattern, sembako categories.
- `laundry/laundry_screen.dart` — service picker with the 4 server schedule slots inline (`Pagi 07–10`, `Siang 11–14`, `Sore 15–18`, `Malam 19–22`) — reuse the 2×2 grid from `step_order_summary.dart` `_DeliveryTimeBlock`.

**Routes**: wire `/food`, `/grocery`, `/laundry` if not already — they currently funnel into `/ordering-flow?type=food|grocery|laundry`. Decide whether merchant list lives before or inside the ordering flow.

**Decision pending**: design has merchant list as separate screen; current code skips merchant list and goes straight to product grid. Match the design — add merchant list as Step 0 of the flow OR a route before `/ordering-flow`.

**Estimate**: 1.5 days. ~6 new files + router patch.

---

## Iteration 4 — Partner: Dashboard + Product Detail

**Why fourth**: mode-gate is in place but the actual partner workspace is unchanged.

**Scope** — `apps/mapalus_partner/lib/app/modules/`:
- `home/dashboard/dashboard_screen.dart` — rebuild per `screens-partner.jsx` ScrPartnerDashboard. Top stat row (revenue, pesanan hari ini, rating), incoming orders list with accept/reject actions, today's products performance.
- `home/products/product_detail_screen.dart` — partner product editor: photo with "Ganti foto" overlay, availability switch (use Material `Switch` — themed brand-on already), name/price/category/description fields via `MField`, 30-day performance stats card.
- Wire mode gating into dashboard — read `partnerModeProvider`, hide Laundry-irrelevant sections when mode is `foodGroceries` and vice versa.

**Persist**: open the `partner_mode` Hive box in `apps/mapalus_partner/lib/main.dart` before `runApp` so the gate redirect resolves on cold start. Currently `mode_gate_screen.dart` opens lazily — fine for runtime but the gate flickers on launch.

**Estimate**: 1.5 days. ~2 rewrites + main.dart patch.

---

## Iteration 5 — Partner: Driver flow + Orders + Settings

**Scope**:
- Driver schedule screen — list of accepted slots with swipe-to-confirm (`MSwipeToConfirm`) for "Tiba di tujuan".
- Driver active trip — map + status banner + customer card + swipe-to-confirm for delivery confirmation.
- `orders_list/orders_list_screen.dart` partner side — Aktif/Selesai tabs.
- `order_detail/order_detail_screen.dart` partner side — accept/reject/dispatch actions.
- `auth/`, `signing/`, `partner_settings/`, `account_settings/` partner side — restyle with DS widgets.

**Estimate**: 2 days. ~5 rewrites.

---

## Iteration 6 — Restyle leftovers + ancillary

**Scope** — `apps/mapalus/lib/app/modules/`:
- `cart/` — placeholder; currently routed via `ordering_flow`. Decide: delete the standalone module if redundant, or rebuild as the cart-only entry point.
- `payment/`, `location/`, `notifications/`, `ordering/` — verify each renders correctly with cascade-only styling. Restyle if it diverges from design.
- `app_icon` + splash — design has `M` mark with brand glow. Generate via `flutter_launcher_icons` config in app pubspecs. Splash via `flutter_native_splash`. Both use `BaseColor.canvas` background and brand `M` mark.

**Estimate**: 1 day.

---

## Iteration 7 — QA, polish, ship

- **Boot both apps** on a real device (Android + iOS). Walk every screen against the corresponding artboard in `screens.html`. Read the JSX source — do not render the prototype.
- **Add golden tests** for at least the main hub screens: home, orders list, profil hub, partner dashboard. `flutter_test` with golden file matchers, sized to a phone viewport, dark only.
- **Fix any drift** found during walk-through. Common offenders: spacing, font weights on display headings, focus glow on inputs, border-tone on disabled states.
- **Verify no regressions** on existing flows: signing → home → service → product detail → cart → checkout → payment → tracking → orders list → profil hub. Partner: signing → mode gate → dashboard → product detail → order detail.
- **Run melos test** (currently no tests exist; this iteration is also when to add a few smoke tests).

**Estimate**: 1 day.

---

## Open questions / decisions to make

1. **Voucher persistence** — `step_cart_review.dart` keeps the applied voucher in local screen state. Should it move into `cartProvider` so it survives navigation away from cart? Likely yes; needs `CartState.voucher` field + `cartProvider.applyVoucher` / `removeVoucher` methods.
2. **Merchant list** — design has it as a distinct screen between home and product grid. Current code skips it. Confirm with stakeholder before adding the extra route hop.
3. **Partner mode switch** — currently locks to first choice forever via Hive. Design says "must finish active orders before switching". Add a "Ganti layanan" button in partner settings that checks for active orders and either swaps mode or shows a warning toast.
4. **Cart standalone module** — keep or delete `apps/mapalus/lib/app/modules/cart/`?
5. **Onboarding screen** — design has a separate onboarding (M mark + "Halo, Manado" tagline). Currently signing screen jumps straight to phone entry. Decide whether to add a first-run onboarding gate.

Resolve these in iterations 1–4. Don't accumulate them.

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
├── order_detail/           ✅ rebuilt
├── orders/                 ⏳ Iteration 2
├── account_settings/       ⏳ Iteration 1
├── food/                   ⏳ Iteration 3
├── grocery/                ⏳ Iteration 3
├── laundry/                ⏳ Iteration 3
├── cart/                   ⏳ Iteration 6
├── payment/                ⏳ Iteration 6
├── location/               ⏳ Iteration 6
├── notifications/          ⏳ Iteration 6
└── ordering/               ⏳ Iteration 6

apps/mapalus_partner/lib/app/modules/
├── mode_gate/              ✅ new (this run)
├── home/dashboard/         ⏳ Iteration 4
├── home/products/          ⏳ Iteration 4
├── home/orders/            ⏳ Iteration 5
├── orders_list/            ⏳ Iteration 5
├── order_detail/           ⏳ Iteration 5
├── auth/                   ⏳ Iteration 5
├── signing/                ⏳ Iteration 5
├── partner_settings/       ⏳ Iteration 5
└── account_settings/       ⏳ Iteration 5
```

---

## Done criteria

The revamp is "done" when:

- Every screen named in `screens.html` has a matching Flutter implementation.
- Both apps boot and the golden path runs without crashes on Android + iOS.
- `melos analyze` + `melos format` + `melos test` all pass clean.
- A QA pass against `screens.html` finds no layout drift > 4pt or colour mismatch on any screen.
- Open questions above all answered and reflected in code.
