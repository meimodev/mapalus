# Mapalus — Domain glossary

Canonical terms for the consumer app. Glossary only — no implementation detail.

## Pesanan (Order)

- **Aktif** — an order still in flight: status is `placed`, `accepted`, or
  `delivered`. Shown in the "Aktif" tab of the Pesanan list, with a live count.
- **Riwayat** — a settled order: status is `finished`, `canceled`, or
  `rejected`. Shown in the "Riwayat" tab. (The design source merges Selesai and
  Dibatalkan into one history tab; the revamp plan's older 3-tab wording is
  superseded.)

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
