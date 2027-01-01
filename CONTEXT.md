# Mapalus — Domain glossary

Canonical terms for the consumer app. Glossary only — no implementation detail.

## Pesanan (Order)

- **Nomor pesanan** — the short number people see and read out, `#656231`. The
  database gives it (`orders.number`): unique, and not in order, so it does not
  show how many orders there are. The app's uuid stays the key and is never shown.
- **Aktif** — an order still in flight: status is `placed`, `accepted`, or
  `delivered`. Shown in the "Aktif" tab of the Pesanan list, with a live count.
- **Riwayat** — a settled order: status is `finished`, `canceled`, or
  `rejected`. Shown in the "Riwayat" tab. (The design source merges Selesai and
  Dibatalkan into one history tab; the revamp plan's older 3-tab wording is
  superseded.)

## Status pesanan (Order lifecycle)

- The single status vocabulary shared by both apps: `placed` → `accepted` →
  `claimed` → `inTransit` → `delivered` → `finished`, with `rejected` and `canceled` as terminal
  off-ramps. Each forward transition stamps its own moment: **dikonfirmasi**
  (`confirmedAt`, set on `accepted`), **diantar** (`deliveredAt`), **selesai**
  (`finishedAt`).
- **Partner-facing verbs**: *Terima* (placed→accepted), *Tolak*
  (placed→rejected, carries an alasan/`cancelReason`). From there the **kurir**
  acts: claim, pick up, *Tandai Diantar* (inTransit→delivered). Neither has a
  verb for delivered→finished.
- **Actor split** — the partner accepts, the kurir takes the order up to and
  including `delivered` (ADR-0013); the **consumer** is the actor for delivered→finished, by leaving
  a Penilaian (confirm-receipt). Besides **Batalkan** (below), the consumer
  takes no earlier transition.
- **Selesai otomatis (auto-finish)** — the platform's backstop: an order still
  `delivered` 24 hours after `deliveredAt` is stamped `finished` by a scheduled
  job, so a consumer who never rates cannot leave an order in flight forever.
- **Aktif** vs **Riwayat** (see below) are derived views over this status, not
  separate states.
- **Batalkan (consumer cancel)** — the consumer cancels their own order with
  "Batalkan pesanan", only while it is `placed` (before the partner accepts).
  The partner is told. Once accepted, ending the order is the partner's act.

## Penilaian (Rating)

- **Penilaian** — the consumer's confirm-receipt act: feedback left on a
  `delivered` order, from the order-detail screen, and the act that stamps the
  order `finished` (see "Actor split"). One Penilaian per order. It captures a
  **product rating** for at least one product of the order, a **driver
  rating**, free-text **ulasan**, and a set of quick
  **tags**. **Selesai otomatis** does not close the rating window: a `finished`
  order with no Penilaian yet can still be rated.
- **Product rating** — 1 to 5 stars for one product. A product shows the average
  of its own stars. The shop gets no stars of its own: the **merchant rating** is
  the average of all stars its products ever got, also those since deleted. Before
  the first star both show "Baru". `rate` in a Penilaian is the average of that
  one order.
- **Driver rating** — the driver score in a Penilaian. Formerly an *orphan*
  (captured and stored but with no Driver entity to aggregate against). With the
  **Kurir** persona and the **Driver** entity, a driver-fulfilled order carries a
  real `driverId`, so the driver rating now aggregates onto that Driver's score
  (mirroring how product ratings aggregate onto a Partner).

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
  supported state: adding from another Partner replaces the basket, after the buyer agrees.

## Stok (Stock)

- **Stok** — how many of a product can still be ordered. Placing an order lowers it; a
  rejected or cancelled order gives it back. The database does both, so it holds for every
  way an order can end. At 0 the product is **Habis**: buyers no longer see it.
- Laundry is a service and has **no stok**. Stok is a whole number: 1.5 kg takes 2.
- An app writes the stok only when the merchant changed that field, so another edit never
  undoes a sale.

## Voucher

- **Voucher** — a redeemable code carrying a **discount fraction** of the product
  subtotal (not a flat amount). `diskon voucher = harga produk × fraction`. There
  is one voucher model across the flow; a code is resolved to a Voucher by a single
  redemption step, in the database. An unknown code is an error, never a silent discount.
  A customer uses a code **once**; a rejected or cancelled order gives the use back.
  Every code that works is **offered to every customer** who has not used it, at checkout and
  under Voucher saya. There is no private code yet.

## Waktu pengantaran (Delivery time)

- **Waktu pengantaran** — the delivery slot chosen on the order-summary step. One
  of four named slots (`now`, `morning`, `noon`, `afternoon`), each with an
  off-peak discount fraction applied to the ongkir.
- **Aktif (slot enabled)** — admin kill-switch on a slot. A disabled slot is never
  offered, regardless of clock. Defaults to on; flipped only to retire a slot.
- **Buka (slot open)** — whether a slot is selectable *right now*, derived from
  the clock — never stored. A slot is **selectable** only when it is both
  *aktif* and *buka*. For a scheduled slot, *buka* is always true: a passed
  window rolls to its next occurrence (see **Antar nanti**), so only **Antar
  sekarang** is ever closed by the clock. (The legacy single `available` flag
  conflated *aktif* and *buka*, which is how a never-reset flag produced dead
  tabs.)
- **Antar sekarang** — the on-demand `now` slot: deliver as soon as a driver is
  assigned. Selectable while *aktif* and within operating hours; a future
  driver-presence signal may further gate it.
- **Antar nanti** — a scheduled named slot. Resolves to the slot's **next
  occurrence**: later today if its window hasn't passed, otherwise the same slot
  tomorrow. (There is no calendar/date picker; scheduling never reaches beyond
  the next occurrence.)
- **Jam operasional** — the single global open/close band the platform dispatches
  within. Governs *buka* for **Antar sekarang** (which has no window of its own). Not a
  shop's own hours: see "Jam buka toko".
- **Diskon waktu antar** — the per-slot discount fraction applied to the delivery
  fee (not the order total), shown as its own line in Ringkasan biaya.

## Titik lokasi mitra (Partner map point)

- **Titik lokasi** — the Partner's geographic point (the lat/long on its
  Location), distinct from **Alamat toko**, the human-readable address text on
  the same Location. The two are facets of one place: the address is typed, the
  point is dropped on a map. Only the point is the **origin** the ongkir
  distance is measured from (to the consumer's delivery location). The shop lists measure
  from it too, but to where the phone is, so that distance can differ from the ongkir's.
- **Belum diatur (unset point)** — a Partner whose point was never placed. Such a
  Partner contributes **no distance** to the ongkir (the fee falls back to its
  base/weight component) rather than a wrong, far-off distance. A merchant must
  set the point before its profile is operational; the point is required, the
  address text is not.

## Nomor telepon (Phone)

- **Masuk (login)** — the same in both mobile apps: phone OTP **or** a
  Google account. The admin console takes a Google account only. An account is known
  by its login id, not by its phone or email, and needs a verified phone or email
  before it can register a profile. Someone who logs in with Google gives
  a name, and on Android may confirm the number of the SIM.
- **Nomor terverifikasi (verified phone)** — a number proven with an SMS code, by logging in
  with it or by adding it to a Google login. A **pendaftaran kurir** needs one.
- **Ganti nomor (change of number)** — someone who is signed in moves their login to another number
  with an SMS code to the new one. Running orders follow, finished ones keep the old number. For a
  kurir or merchant who lost the SIM and has no Google login, an admin does it. See
  [ADR-0022](docs/adr/0022-change-login-number.md).
- **Nomor SIM (confirmed phone)** — the number Android gives for the SIM in the phone, which
  someone confirms when they register with Google. Good enough to order, without an SMS
  code. Whoever wants another number, or has an iPhone, verifies it at the first order.
- **Nomor telepon** — a user's phone number. The canonical
  form is **E.164** (`+62…`). At sign-in the user types only the national part
  (the `+62` is a fixed prefix); any shape they enter (leading `0`, leading `62`,
  `+62`, or bare, with or without spaces) normalizes to the same E.164 value used
  for OTP and for user lookup. The leading-`0` national form (`08…`) survives only
  for display.

## Profil

- **Profil hub** — the bottom-tab account home. Tapping the profile card opens
  **Edit profil**; grouped rows route to the Akun and Aplikasi sub-screens.
- **Utama** — the primary/default marker on a saved address or e-wallet.

## Laundry

- **Pilih laundry** — a laundry order goes to one Partner the consumer picks from a
  list, like food. Weight is entered in kg and priced from that shop's own service.

## Tamu & gerbang masuk (Guest & login gate)

- **Tamu (Guest)** — a session with no signed **UserApp**. There is no anonymous
  account; a Tamu is simply the unauthenticated state, free to browse Beranda and
  Cari and to assemble/view the **Keranjang**. Becomes a signed user only through
  the **Signing** flow (see "Masuk").
- **Gerbang masuk (Login gate)** — the boundary a Tamu cannot cross without
  signing in. Three gates: the **Profil** tab, the **Pesanan** tab, and
  **checkout** (entering the ordering flow from the Keranjang). Building and
  viewing the cart is *before* its gate; placing an order is *after*.
- **Maksud tertunda (Pending intent)** — the action a Tamu attempted at a gate.
  On successful Signing the gate resumes that intent (lands on the requested tab,
  or continues into checkout) rather than dropping the user home.

## Revamp execution

- **Cascade-only** — a screen that picks up a new look *only* because the tokens
  changed under it, while the screen itself is still raw Flutter widgets (`AppBar`, `Container`,
  `AlertDialog`) never rebuilt on the `mapalus_ds` kit. **Cascade-only is not
  "done."**
- **DS-widget rebuild** — making a cascade-only screen done: swap raw widgets for
  `mapalus_ds` components (`MAppBar`, `MCircleBack`, `MCard`, `MBadge`, `MButton`,
  `MField`, `MEmptyState`, `MBottomSheet`, `MTabBar`). A token *rename* alone is a
  visual no-op.
- **PartnerMode** — the partner persona, set at the mode-gate and remembered on the
  phone **per account**, so the next person on a shared phone picks their own. The
  merchant modes need a shop; without one only the delivery courier is offered. Four
  personas: `foodGroceries` and `laundry` (order-*receiving*
  merchants), `driver` (intercity *passenger* trips — pax-based,
  dummy/unbacked, and **hidden from the mode-gate until it is real**),
  and the delivery-courier persona (below). The intercity `driver` and the
  delivery courier are distinct personas that happen to both drive; they are not
  the same mode.
- **Ganti layanan (mode escape)** — the act of leaving the current PartnerMode:
  clearing the persisted mode returns the account to the mode-gate. **Invariant:**
  the escape (Ganti layanan + Keluar) must be reachable from *every* mode's
  dashboard and in *every* load/verification state — a merchant via Settings, a
  `driver`, and a `kurir` whether `none`/`pending`/`approved` or even when the
  Partner data load fails. A persona must never be stranded in a mode with no way
  out. The escape affordance is therefore keyed off PartnerMode alone, never gated
  behind merchant (Partner) data that driver/kurir accounts may not have.

## Super admin

- **Super admin** — the platform operator persona, distinct from both the
  consumer (**UserApp**) and the partner/**Kurir** personas. Not a mobile role:
  the super admin works from a **big-screen web console** (`apps/super_admin`),
  separate from the two mobile apps but sharing the `mapalus_flutter_commons`
  package and the same theme tokens. Login is with a
  Google account only. Only accounts listed in the `admins` table get in, and the
  console has no sign-up. Admins are added by hand in the database. (Supersedes the legacy
  in-partner-app admin: the hardcoded `kAdminPhones` allowlist and the
  Settings → "Verifikasi Kurir" entry.)
- **Powers** — the operator-only acts the rest of the platform defers to:
  **Verifikasi kurir** (approve/suspend a `pending` Driver — see *Pendaftaran
  kurir*), **Kurir** (put a kurir's name, vehicle and plate right,
  suspend and reactivate), **Ganti nomor login** (of a kurir or shop that lost its
  number, after checking who it is) and the slot **kill-switch** (toggle a Waktu pengantaran slot's
  *Aktif* flag). These are the platform's vetting and configuration gates.
- **Antrean vs Riwayat (verifikasi kurir)** — the Verifikasi kurir power has two
  views over the same Driver population. **Antrean** is the live vetting queue:
  the `pending` Drivers awaiting a decision, worked as an action surface
  (inspect, then Setujui/Tolak). **Riwayat** is the settled-decision view: the
  Drivers a decision has already landed on (`approved` or `suspended`),
  presented read-only for audit — *who* decided and *when*. A decision records
  the deciding operator and its moment; re-deciding a Driver overwrites that
  single record (there is no per-event log yet). Acting on a settled Driver
  (reactivating a suspended kurir, suspending an approved one) happens on the
  **Kurir** page, not in Riwayat. An admin never adds a kurir there: they sign up
  themselves. A suspended kurir no longer sees an order they carry, so the page
  names it first.

## Pengantaran lewat kurir (Driver-fulfilled delivery)

- **Kurir (delivery driver)** — a fourth PartnerMode persona who *fulfills*
  delivery of another merchant's order, as opposed to the intercity `driver` who
  carries passengers. Scope is **food & laundry orders only** for now: the pool
  spans `foodGroceries` and `laundry` merchant orders, not intercity trips. The
  kurir is the long-missing **Driver entity on an order** that the orphan
  **Driver rating** (see Penilaian) has been waiting for.
- **Driver (entity)** — a kurir's identity is its own model and
  table, *not* a `Partner` (a Partner is a merchant: menu, open hours,
  category). `driverId` on an order points at a Driver, which is also the
  aggregation target the orphan **Driver rating** has lacked. The two *models*
  stay separate — a Driver carries no menu, a Partner carries no trips — but a
  single account may own **both** a Partner and a Driver record and switch between
  merchant and kurir mode (dual identity). The mode-gate's "active orders" guard
  must therefore span both roles: an account with an unfinished merchant order *or*
  an unfinished kurir claim cannot switch modes. The intercity `driver` mode is
  **currently unguarded** — it has no backing trip entity, so the guard's two
  clauses (merchant order, kurir claim) trivially pass. When `driver` trips become
  backed (a real trip model), a third guard clause must block switching mid-trip.
- **Pendaftaran kurir (Driver onboarding)** — self-serve, and open to anyone: a
  kurir does **not** need a shop. Tapping the kurir card
  at the mode-gate launches a registration that creates the Driver record. A new
  Driver starts **`pending`** and cannot see the pool or claim until an admin
  (`super_admin`) approves it; an unapproved kurir's dashboard shows "menunggu
  verifikasi." Approval is a vetting gate because a kurir physically holds
  customers' goods. The registration asks for a photo of the KTP and a selfie
  with it, which are kept until the kurir asks to delete them or deletes the account
  (ADR-0018), and for the bank account
  that a Penarikan saldo is transferred to.
- **Only kurir deliver** — a merchant never delivers an order (ADR-0013).
  Accepting an order puts it in the kurir pool; there is no other path.
- **Bayar ke kurir** — the consumer pays the kurir on arrival, in cash or by
  transfer. The app takes no payment itself.
- **Pool & claim** — an accepted order sits claimable while `accepted` with no
  driver yet. A kurir **claims** it, which stamps `driverId` and flips status to
  `claimed`. Nobody is assigned: an order that is **due** is **offered** (below), one for
  later is taken from the **Antrean** by whoever is first.
- **Due** — an "Antar sekarang" order, or one whose slot starts within 30 minutes: it needs a kurir now.
- **Penawaran (offer)** — a due order rings for the best three kurir one at a time, then for everyone who is
  suitable, then for the **Kurir Mapalus** too (ADR-0021). Only who was offered it can see and claim it.
- **Kurir Mapalus (cadangan)** — one of Mapalus' own kurir, marked by an admin on the **Kurir** page. They have no
  switch: they ring only as the last attempt, in all operating hours.
- **Siap diambil (ready time)** — in how many minutes the shop has the order ready, asked when it accepts.
- **Satu jalan** — two orders of one shop that one kurir brings in one trip.
- **Siap terima pesanan (on duty)** — the kurir's own switch, off by default, and turned off by
  **Ganti layanan**. It decides whether the phone rings, and while it is on the
  database knows where the kurir is. Three offers in a row without an answer turn it off. The **Antrean** is open either way.
- **Alarm pesanan (order alarm)** — a full-screen ring for an order that waits for an answer (ADR-0017). At the
  shop: every `placed` order, while the shop is open, until it is accepted, rejected or canceled. For
  a kurir: a due order that is offered to them. **Tolak** or **Lepas** stops
  it for that kurir and that order; no answer does not. Until it is taken it stays on their Dashboard.
- **Antrean** (kurir) — the orders in the pool that are not due yet.
- **Belum ada kurir (unclaimed order)** — while nobody claims, kurir are asked again
  during operating hours: every 10 minutes for one that is not due, every 3 for one that is. The merchant is told once.
  The merchant may **Batalkan** an order that is `accepted` and not yet claimed. After **3 hours** (counted from the delivery slot
  if that is later) it is canceled automatically and both sides are told.
- **Order lifecycle** — `placed → accepted → claimed → inTransit →
  delivered → finished`. **claimed** = a kurir owns it and is heading to the
  merchant to collect. **inTransit** = kurir has the order and is moving to the
  consumer (the single pickup/en-route event; there is no separate "picked up"
  status). The **kurir stamps `delivered`** at drop-off; the merchant never does.
- **Aktif** coverage — `claimed` and `inTransit` are in-flight, so both fall in
  the **Aktif** view alongside `placed`/`accepted`/`delivered`. **Selesai
  otomatis** still fires only from `delivered`; the new statuses do not change the
  auto-finish backstop.
- **Lepas (release)** — a kurir verb that returns a claimed order to the pool:
  clears `driverId` and flips `claimed → accepted`. Allowed **only from
  `claimed`** — before the kurir has physically collected the goods. A scheduled
  backstop auto-releases a `claimed` order left idle too long (same pattern as
  **Selesai otomatis**).
- **Pendapatan kurir (Driver earnings)** — display-only for now. The kurir's
  Riwayat tab sums the `deliveryFee` (full ongkir, no platform cut yet) of that
  kurir's `delivered`/`finished` orders. There is **no payout/settlement engine** yet;
  reconciliation is offline. The plan is `docs/COURIER_BALANCE_PLAN.md`. A commission split is later scope.
- **Tampilan konsumen (Consumer-side)** — because `claimed`/`inTransit` are
  shared statuses, the consumer order view renders them ("kurir ditugaskan" /
  "kurir dalam perjalanan") and shows a **driver card** (kurir name + phone, tel:
  contact) once a kurir has claimed the order. The driver rating wires to the order's
  `driverId`. Live map / location tracking is out of scope for now.
- **Notifikasi kurir (Driver notifications)** — push (FCM) fires on key events:
  approved kurir are notified when a new needs-driver order enters the pool, the
  merchant when their order is `claimed`/`inTransit`/`delivered`, and the consumer
  on `claimed`/`inTransit`. Pool-entry broadcast of an order for later targets **all approved kurir** for
  now, and one for now is an **Alarm pesanan**; **geo-scoping** (per-area routing) is acknowledged later scope, not a v1
  mechanic.
- **Point of no return** — `inTransit` cannot be released. Once the kurir holds
  the goods they must complete `delivered`; an abandon-while-holding is a manual
  support case, not a self-serve flip, and the auto-release backstop never touches
  `inTransit`.

## Mitra (Partner) — admin sense

- **Partner** — a merchant entity. Distinct from the **account** (`UserApp`) that
  logs into the partner app: a `UserApp` carries a `partnerId` pointing at the
  Partner it operates.
- **Mendaftarkan mitra (admin provision)** — the admin act of bringing a Partner
  online end-to-end: create the Partner *and* invite a merchant **phone or email**.
  Admin mints no login account. Whoever signs in with that verified contact gets the
  shop, without registering first; an account that already exists gets it the next time
  the app starts. A contact that already runs another shop is refused, and the invited
  contact is fixed at provision time.
- **Menonaktifkan (deactivate)** — the only "delete" an admin has over a Partner:
  flip `isActive` off. The Partner is hidden from consumers but its products and
  historical orders (which reference its id) stay intact. There is no hard delete;
  deactivation is reversible.
- **Admin is not an order actor** — the console never advances an order (see
  "Actor split"). One exception: an admin may close an order the customer did not
  pay for (see "Pesanan tidak dibayar").

## Jam buka toko (Shop hours)

- **Jam buka toko** — when one shop takes orders, in Manado time. Outside it the shop shows
  as *Tutup* and only takes orders for a later slot in which it is open. A shop without
  hours is always open. See ADR-0016. The partner app calls it "Jam operasional".
- **Jam biasa** — the open and close hour of every day that has none of its own. Closing at
  or before the opening hour means past midnight; the same hour twice is 24 hours.
- **Jadwal mingguan** — the days that differ from the jam biasa: other hours, or closed.
- **Tutup / buka sekarang** — the shop closes or opens by hand, against its hours. Ends by
  itself at its next opening. Not *Menonaktifkan*, which only an admin does.

## Saldo (Balance)

- **Saldo** — what Mapalus holds for a kurir or a shop: the sum of its lines, which
  are only ever added. One account that is both has two. See ADR-0014.
- **Isi saldo (top-up)** — a kurir or a shop transfers money to Mapalus's bank account and
  sends the proof in the app. A shop does it to pay back what it owes. The saldo goes up when an admin has seen the money and confirms it, or
  says no with a reason. One at a time. See ADR-0020.
- **Potongan (cut)** — what a claim takes from the kurir's saldo: the order total
  minus the ongkir. A Lepas gives it back.
- **Biaya layanan (service fee)** — what the customer pays Mapalus per order. It is
  part of the total, never lowered by a Voucher.
- **Komisi (commission)** — Mapalus's share of the food price, before any Voucher and
  never of the ongkir. Taken from the shop's saldo at pickup, as its own line.
- **Pendapatan toko (shop income)** — food price minus Komisi. What a shop's screens
  show, never the total the customer pays.
- **Transfer keluar (payout)** — saldo sent to a bank account: a shop's every Monday.
- **Penarikan saldo (withdrawal)** — a kurir or a shop asks for their saldo on their bank
  account. The amount leaves the saldo at once. An admin approves it (*Disetujui*), then
  transfers and records it (*Sudah ditransfer*), or says no with a reason (*Ditolak*), which
  gives it back. One at a time. See ADR-0019.
- **Koreksi (correction)** — an admin's line with a reason, such as a refund. It may
  take a saldo below zero.
- **Pesanan tidak dibayar (unpaid order)** — closed by an admin as `canceled`. The
  kurir gets the cut and the ongkir back, the shop keeps its money, Mapalus bears it.

## Perlu tindakan (admin action queue)

- **Perlu tindakan** — the dashboard's "needs action" surface: the things an
  operator must look at, distinct from passive metrics. Four kinds today:
  - **Isi saldo** — transfers of kurir and shops to check (deep-links to Isi saldo).
  - **Penarikan saldo** — withdrawals to approve or to transfer (deep-links to
    Penarikan).
  - **Antrean kurir** — pending kurir verifications (the actionable queue; deep-
    links to Verifikasi kurir).
  - **Order tersendat (stuck order)** — an order still `placed` with no
    `confirmedAt` more than **30 minutes** after `createdAt`: the partner has not
    yet *Terima*/*Tolak*-ed it. Surfaced **read-only** with the partner's contact
    so the operator can chase the merchant out-of-band; admin takes no order
    action on it (preserves "Admin is not an order actor"). The 30-minute mark is
    a fixed threshold, not an admin setting.
