# Mapalus — Domain glossary

Canonical terms for the consumer app. Glossary only — no implementation detail.

## Pesanan (Order)

- **Aktif** — an order still in flight: status is `placed`, `accepted`, or
  `delivered`. Shown in the "Aktif" tab of the Pesanan list, with a live count.
- **Riwayat** — a settled order: status is `finished`, `canceled`, or
  `rejected`. Shown in the "Riwayat" tab. (The design source merges Selesai and
  Dibatalkan into one history tab; the revamp plan's older 3-tab wording is
  superseded.)

## Keranjang (Cart)

- **Keranjang** — the basket being assembled: the product orders, the note, and the
  chosen voucher. It is the **single source of truth** for everything the buyer
  picks. Downstream checkout screens read from it; they do not keep their own copy
  of products or voucher.
- **Ringkasan (Summary)** — the checkout aggregator. Owns only the *checkout*
  choices: delivery location, waktu pengantaran, payment method. Products, weight,
  and voucher are **derived** from the Keranjang, never re-snapshotted.
- **Single-partner invariant** — a Keranjang holds products from exactly one
  Partner. The order's `partnerId` is that partner. A mixed-partner basket is not a
  supported state.

## Voucher

- **Voucher** — a redeemable code carrying a **discount fraction** of the product
  subtotal (not a flat amount). `diskon voucher = harga produk × fraction`. There
  is one voucher model across the flow; a code is resolved to a Voucher by a single
  redemption step (Firestore-backed redemption is future scope — today the resolve
  step is a stub). An unknown code is an error, never a silent discount.

## Waktu pengantaran (Delivery time)

- **Waktu pengantaran** — the delivery slot chosen on the order-summary step. One
  of four named slots (`now`, `morning`, `noon`, `afternoon`), each with an
  off-peak discount fraction applied to the ongkir.
- **Aktif (slot enabled)** — admin kill-switch on a slot. A disabled slot is never
  offered, regardless of clock. Defaults to on; flipped only to retire a slot.
- **Buka (slot open)** — whether a slot is selectable *right now*, derived from the
  clock against the slot's window — not stored. A slot is **selectable** only when
  it is both *aktif* and *buka*. (The legacy single `available` flag conflated
  these two, which is how a never-reset flag produced dead tabs.)
- **Antar sekarang** — the on-demand `now` slot: deliver as soon as a driver is
  assigned. Selectable while *aktif* and within operating hours; a future
  driver-presence signal may further gate it.
- **Antar nanti** — a scheduled named slot. Resolves to the slot's **next
  occurrence**: later today if its window hasn't passed, otherwise the same slot
  tomorrow. (There is no calendar/date picker; scheduling never reaches beyond
  the next occurrence.)
- **Jam operasional** — the single global open/close band the platform dispatches
  within. Governs *buka* for **Antar sekarang** (which has no window of its own).
- **Diskon waktu antar** — the per-slot discount fraction applied to the delivery
  fee (not the order total), shown as its own line in Ringkasan biaya.

## Nomor telepon (Phone)

- **Nomor telepon** — a user's phone number, the auth identity. The canonical
  form is **E.164** (`+62…`). At sign-in the user types only the national part
  (the `+62` is a fixed prefix); any shape they enter (leading `0`, leading `62`,
  `+62`, or bare, with or without spaces) normalizes to the same E.164 value used
  for OTP and for user lookup. The leading-`0` national form (`08…`) survives only
  for display.

## Profil

- **Profil hub** — the bottom-tab account home. Tapping the profile card opens
  **Edit profil**; grouped rows route to the Akun and Bantuan sub-screens.
- **Utama** — the primary/default marker on a saved address or e-wallet.

## Revamp execution

- **Cascade-only** — a screen that picks up the new look *only* because the legacy
  token aliases (`BaseColor.background/foreground/accent/muted`,
  `BaseTypography.heading/bodyMedium/small/label`) point at the new palette, while
  the screen itself is still raw Flutter widgets (`AppBar`, `Container`,
  `AlertDialog`) never rebuilt on the `mapalus_ds` kit. **Cascade-only is not
  "done."**
- **DS-widget rebuild** — making a cascade-only screen done: swap raw widgets for
  `mapalus_ds` components (`MAppBar`, `MCircleBack`, `MCard`, `MBadge`, `MButton`,
  `MField`, `MEmptyState`, `MBottomSheet`, `MTabBar`). A token *rename* alone is a
  visual no-op — the legacy aliases are exact (`background == canvas`,
  `foreground == inkHi`, `accent == brand`, `muted == inkLo`).
- **PartnerMode** — the partner persona: `foodGroceries`, `laundry` (both
  order-receiving merchants) or `driver` (intercity trips). Set at the mode-gate,
  persisted in Hive.
