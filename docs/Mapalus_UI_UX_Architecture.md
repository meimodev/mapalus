# Mapalus UI and UX

How the three apps look and behave. Read it before building or changing a screen. The words used for
orders, shops and couriers are in `CONTEXT.md`; the reasons behind the fonts and the two modes are in
[ADR-0015](adr/0015-all-sans-fonts-and-light-mode.md).

The code has the last word on a value: `app_colors.dart`, `app_text.dart` and `base_size.dart` in
`packages/mapalus_flutter_commons/lib/shared/theme/`, and `admin_theme.dart` for the console. The
mock-ups in `design/` (apart from `type-and-light-preview.html`) show the look before December 2026.

## 1. Design tokens

### Color

Every app has a dark and a light version. The user chooses **Ikuti sistem** (the default), **Terang**
or **Gelap** under "Tampilan". Read a color through the context, `context.colors.surface`, so that an
open screen follows the mode. Never write a color value in a screen.

| Token | Dark | Light | For |
|---|---|---|---|
| `canvas` | `#1A1B1F` | `#FAF8F5` | Page |
| `surface` | `#2C2E33` | `#FFFFFF` | Card |
| `surfaceAlt`, `surfaceHi` | `#34363C`, `#3D4046` | `#F2EEE8`, `#E9E4DC` | Something on a card, in two steps |
| `sheet` | `#34363C` | `#FFFFFF` | Dialog, bottom sheet, menu |
| `paper`, `onPaper` | `#F5F2EC`, `#1A1B1F` | `#FFFFFF`, `#1A1B1F` | The order slip and its text |
| `border`, `borderStrong` | `#3A3D44`, `#4A4E57` | `#E5E0D8`, `#8F8A82` | Lines and edges |
| `inkHi`, `ink`, `inkLo` | `#F5F2EC`, `#D7D3CB`, `#9A968D` | `#1C1B19`, `#45433E`, `#66615A` | Text: main, normal, quiet |
| `inkDim` | `#6A675F` | `#8F8A82` | Disabled text only |
| `brand`, `onBrand` | `#F59500`, `#1A1206` | the same | Amber **shapes**: fills, icons, dots, switches, borders; and what lies on a fill |
| `brandInk` | `#F59500` | `#1C1B19` | Accent in **small text**, and an icon that is a button without a label |
| `success` | `#46C28C` | `#0F6843` | Done, active |
| `warning` | `#F0B429` | `#6B4700` | Waiting |
| `danger` | `#E5484D` | `#B3242A` | Refused, canceled, delete |
| `info` | `#7AA2F7` | `#2C57B8` | Note |

- Amber is the only accent, and the same `#F59500` in both modes. On white it is only 2.3:1, so what must be read
  or found takes `brandInk`, which is dark in light mode. An icon in `brand` has its label beside it.
- The one exception is a few words at display size, such as the name on Beranda: those are `brand`.
- `successSoft` and the like are the tint behind text or an icon of the same color. Do not put them on `surfaceHi`.
- No background is pale amber. What stands out in the brand color is dark brown in both modes; in light that is
  `brandTile`, `#2A2118`: behind an icon, a badge, a chip, a chosen card or row, the new order, the active
  delivery and the sign of an open shop.
  Its words are in `brand`; a whole card or row goes in `OnBrandTile`, which gives everything on it the dark colors. A
  quiet icon, as in the list on Profil, has a thin line around it in light. `tile` in `AppColors` makes both boxes.
- `brandSoft` is only what shows under a finger and over selected text.
- Light is flat: no gradient, and no glow under a button. Dark has them, through `fade` and `glow`. A tint in light is
  only for a status. Two gradients stay in both, because they do a job: the
  light over what is loading, and the edge above the map.
- `fieldBorder` goes around a field, `skeleton` fills what is still loading.
- In light, text reaches at least 4.5:1, except `inkDim`. Check a new pair in both modes.
- A status never depends on color alone: it also has a word, and an icon where there is room.

### Type

Two faces, each with one job, and never a third. No serif.

| Style (`context.text.`) | Face | Size / line, weight | For |
|---|---|---|---|
| `displayLg`, `displayMd` | Gabarito | 36/40, 28/32, SemiBold | Greeting, big titles, dish and shop names, balance, earnings |
| `h1`, `h2`, `h3` | Figtree | 24/30, 20/26, 17/22, SemiBold | Headings, app bar |
| `bodyLg`, `body` | Figtree | 16/24, 14/20, Regular | Text |
| `bodyStrong`, `bodyMedium` | Figtree | 14/20 SemiBold, 15/20 Medium | Row and card titles |
| `caption`, `small` | Figtree | 12/16, Medium and Regular | Times, details |
| `overline` | Figtree | 11/14, SemiBold | Labels above a section, in capitals |
| `button`, `tab` | Figtree | 15/20 SemiBold, 11/14 Medium | Buttons, bottom tabs |
| `mono` | Figtree | 12, Medium, tabular figures | Amounts in a row |

- Only four font files are bundled. For another weight use `.w400`, `.w500` or `.w600`.
  `copyWith(fontWeight:)` does not load the right file.
- Amounts that stand under each other use tabular figures.
- The phone apps follow the text size of the phone up to 1.3 times. Every new screen joins
  `large_text_test.dart`.

### Space and shape

- 8pt rhythm, with 4pt steps for small gaps.
- Radius: 8 small, 12 fields, 16 cards and buttons, 20 dialogs, 28 the top of a sheet.
- A card has a border. Only something that floats above the page has a shadow.

### The admin console

The console uses the same colors and faces with its own sizes in plain pixels (`context.adminText`,
`AdminSpace`, `AdminRadius`) and its own widgets, because the phone sizes scale with the width of the
screen. See [ADR-0007](adr/0007-super-admin-web-console.md).

## 2. Navigation

| App | Main navigation |
|---|---|
| Customer | Bottom tabs: Beranda, Pesanan, Profil |
| Partner, shop | Bottom tabs: Dashboard, Pesanan (with the number of new orders), Produk |
| Partner, courier | Bottom tabs: Dashboard, Antrean (orders for later, with their number), Riwayat, Saldo (only where balances are in use) |
| Console | Side rail that opens on hover |

- "Cara masuk" is the same in both apps. A tap on the number opens the SMS sheet, as "Ganti nomor HP" if there is a
  number already. "Nomor lama tidak aktif?" under the sign-in buttons says what someone can do without the SIM, and ends in WhatsApp.
- A guest may browse and fill the cart. Pesanan, Profil and checkout ask to sign in, and then go on to
  where the guest was going.
- A partner chooses a service (shop or courier) at the first start and changes it in Settings under
  "Ganti layanan".

## 3. Customer app

- **Beranda**: greeting, notification bell, four service cards, last order. Makanan can be ordered.
  Belanja, Laundry and Antar Kota open a page that says what is coming.
- **Ordering**: shop, dishes, cart, "Pengiriman & Bayar". The bar with the cart total appears once
  something is in the cart.
- **Shop**: its rating, distance and whether it is open, with today's hours. "Lihat jadwal" opens the
  whole week. A closed shop comes last in the list. It takes orders for a later slot in which it
  is open, and the first "+" says so ([ADR-0016](adr/0016-shop-hours.md)).
- **Pengiriman & Bayar**: a saved address or a point on the map, "Antar sekarang" or a slot later, a
  voucher, and every part of the price. The customer pays the courier, in cash or by transfer, so there
  is no payment to choose.
- **Detail pesanan**: a timeline of the status, the shop, the courier with a call button, the address,
  the items and the price. "Lacak di peta" opens Google Maps.

## 4. Partner app

Used in a kitchen and on the road: high contrast, large targets, one main action per card.

- **Shop dashboard**: the shop and when it next opens or closes, how many orders are new, today's
  numbers and the balance. The orders themselves are answered on the Pesanan tab, where the one button
  leads. The clock beside the gear says "Buka", lit, or "Tutup", with a lock. It opens "Jam operasional".
- **Jam operasional**: on top the sign on the door, on `brandTile` while the shop is open and a plain card
  while it is closed, with the slider that turns it. Under it one card with the week: the usual hours,
  then seven days from today, each with its next date and a line from 00 to 24, amber where the shop is
  open, with a mark at the time now. The hours repeat every week, and the screen and the sheet say so.
  A tap opens a sheet for those hours, and every sheet saves by itself.
- **Pengaturan**: on top the shop with its photo, name and address, or the courier with name and number. The
  shop's card opens "Profil toko", where the save button stays in reach at the bottom, and says so when
  the point on the map is not set. Then rows in groups, as on Profil: "Cara masuk" with the phone number and
  Google, "Aplikasi" with the service and the
  look, "Bantuan" with WhatsApp and the terms. "Keluar" and "Hapus akun" come last and quiet. All but the
  card shows in every state.
- **Shop orders**: tabs "Baru" (with the number of new orders as a red badge),
  "Diproses", "Sampai", "Selesai". Until a courier picks it up, a card shows
  what to prepare: each product with its quantity, the note and the delivery time. After that one line
  says where the order is, or how it ended. No status badge: the tab and that line say it.
  "Tolak" and "Terima", the longest wait first in "Baru". "Tolak" asks for a reason from
  a list, with "Lainnya" to write one; the customer reads it. An accepted order waits for a courier; a
  shop never delivers ([ADR-0013](adr/0013-only-couriers-deliver.md)).
  "Ekspor" makes a PDF of the orders that came in on the chosen days: by status, with every detail or
  one line each, with or without the customer's name and note. Never the phone number or address.
- **Product**: the photo across the width, then the name, category, price and description as customers
  see them. The switch "Bisa dipesan" saves at once; below it the stock and the weight for the ongkir.
  "Ubah stok" opens a sheet with − and + around the number. It saves only the stock, and not over an
  order that changed it meanwhile: it then shows the new stock and asks to check.
  "Ubah produk" opens the form, the same as for a new product. The save button stays in reach at the
  bottom. Name, price and weight are required, and each problem shows at its field. Leaving with
  changes asks first. A stock changed here is not saved over an order either: nothing is saved, the
  message tells the new stock, and saving again keeps the typed one. Laundry has no stock, and a
  product sold per kilogram asks no weight.
- **Shop, order alarm**: while the shop is open, a new order rings and fills the screen, over the lock screen too,
  always dark. What the shop earns is the largest text, then the products with their quantity and the slot. Only that there is a
  note, not what it says: nothing of the customer. For an order for now "Siap diambil dalam" has four chips (5, 10, 20, 30 minutes) with
  the shop's last answer chosen; the accept sheet of the order has them too. "Terima & panggil kurir" above "Tolak", which asks for the reason, and a bar
  for the 45 seconds left ([ADR-0017](adr/0017-order-alarm.md)). While the phone may not ring full screen, a card on the
  Dashboard asks for the permission.
- **Courier, Dashboard**: answers "what do I do next?". The trip at hand is the one card on `brandTile`:
  where to go as its title, the two stops with a button to the map each, what to collect and the ongkir,
  and the button that ends the step ("Sudah diambil", "Tandai Diantar"). What is already picked up goes
  before what still waits at a shop; the other trips follow under "Setelah itu". Without a trip the card
  leads to the queue, or to Saldo when the balance covers none of the orders in it. A bell
  beside the gear shows if orders for now ring on this phone (filled in brand: on duty); it opens a sheet where a slide
  switches it on or off, so it does not change by accident, and which says that the location is used while it is on. A card asks for the
  location when the phone does not give it. A Mapalus courier has the badge "Kurir Mapalus" instead of the bell. Under the card the orders for now that nobody took yet ("Butuh kurir sekarang") and the
  numbers of today. A courier who is not approved yet sees why, without tabs; the gear to Settings is there
  in every state.
- **Courier, order alarm**: an order that needs a courier now rings and fills the screen, over the lock screen too, always
  dark. The ongkir is the largest text, then the shop, the order it goes in one trip with, its place, when it is ready, the distance and what the
  balance pays. "Ambil pesanan" above "Tolak", and a bar for the time left: 30 seconds when it is theirs alone, 45 when everyone hears it.
  Nothing of the customer ([ADR-0017](adr/0017-order-alarm.md), [ADR-0021](adr/0021-courier-dispatch.md)).
- **Courier, Antrean**: the orders for later, the soonest first. The card answers "is it worth it, and can I do it?": the
  slot and the order number, the shop and the ongkir, then the same two stops as the trip card with a button to the map for the
  shop, what to carry with its weight, and what to collect. Of the customer only the distance: the address shows once the
  order is theirs. "Ambil" goes to the Dashboard. Where balances are switched on, the card says what is taken from the balance,
  or how much it is short ([ADR-0014](adr/0014-courier-and-shop-balances.md)).
- **Courier, Riwayat**: all earnings, then the finished and canceled trips by day.
- **Courier and shop, Saldo**: the balance, then "Isi saldo" and "Tarik saldo". The one they
  use most is filled and comes first: a courier tops up, a shop withdraws. A withdrawal that waits, or whose end was not
  read yet, is a card right under the balance; its status is the only color. The sheet asks for the amount ("Tarik semua" fills it)
  and the bank account, which is remembered for the next time. How it ended also shows as a small notice on the
  Dashboard until it is closed: above a courier's trip, or above a shop's balance ([ADR-0019](adr/0019-balance-withdrawals.md)).
  "Isi saldo" opens a sheet with the account to transfer to and its copy button, the amount, and the photo of the proof. It then waits
  and ends on the same card and notice ([ADR-0020](adr/0020-top-up-requests.md)). A courier's ID stands under the balance, with a copy button.
- **Console, Saldo**: a courier shows with their ID, and is found by name, phone or the start of that ID.
- **Console, Isi saldo**: its own item in the side rail, above Penarikan and with its own number. The longest waiting first, each with the amount, the
  courier with their ID or the shop, and the photo of the proof, which a tap makes larger. "Konfirmasi" asks for the bank reference.
- **Console, Penarikan**: its own item in the side rail, with the number that waits on it. The longest waiting first, each on a card with all the transfer needs: the amount and the account
  number with a copy button, and a warning when the account is in another name than the courier's. The one filled button is the next step: "Setujui",
  then "Catat transfer". The amount left the balance when it was asked for, so the card shows what is left, in red below zero.

## 5. States every screen needs

1. **Loading**: `MSkeleton` in the shape of the content for a list, otherwise `MLoading`.
2. **Empty**: `MEmptyState` with an icon, what is missing and what to do next.
3. **Failed**: a short sentence in Indonesian and "Coba lagi". Never an empty list or a zero that is not
   true.
4. **Busy**: the button shows that it is working and cannot be tapped twice.
5. **Light and dark**: look at a new screen in both. `expectGoldens` compares an image of each.

Use the widgets in `mapalus_ds/` before making a new one. All text for users is in Indonesian.
