# Firebase → Supabase migration plan

Status (2026-12-25): **the move is done in the repository and on the hosted project** (§10), with all 13 migrations
applied. Two parts are open: push on iPhone, and cleaning the old Firebase project. All open work is in
[REMAINING_WORK.md](REMAINING_WORK.md); the dated notes below say what was true on that day.
Premise: the apps are unreleased, so there is **no data migration, no dual-write and no
rollback path to Firestore**. We rebuild the backend clean and delete the old one.

## 1. The short version

- This is a **redesign of the trust model**, not a port. Today every client overwrites whole
  order documents, and the only security rules in the repo are allow-all emulator rules. On Supabase
  the database is directly reachable from the phone, so the rules have to be real.
- **Data moves to Supabase, identity stays on Firebase.** Supabase takes the database, storage,
  realtime, scheduled jobs and order logic. Firebase keeps **Auth** (all three apps) and **push** (the
  two mobile apps). Firestore, Storage, App Check and the four current Cloud Functions go.
- **All three apps get the same login:** phone OTP or email and password, from one shared
  implementation in commons.
- **The first thing to prove is the bridge**: a Firebase token being accepted by Supabase, with the
  right role, for longer than an hour. Everything else depends on it (Phase 0).
- The code seam is good: nearly all data access goes through `FirestoreService` and the repos in
  `mapalus_flutter_commons`. The apps change mainly in sign-in and where they build order transitions.

## 2. Decisions

| # | Decision | Status | Choice |
|---|---|---|---|
| D1 | Login | **Decided** | Firebase phone OTP **or** email and password, identical in all three apps |
| D2 | Can a courier sign up without being a merchant? | **Decided** | Yes. Built in Phase 3 |
| D3 | Which merchant receives a laundry order? | **Decided** | The user picks a laundry, like food. Built in Phase 3 |
| D4 | Client version | Recommended | `supabase_flutter` 2.18.x. v3 is still a `-dev` prerelease, and the SDK sits behind one service |
| D5 | CLI version | Recommended | v3. There is no `supabase/` folder yet. v2.122.0 is installed; upgrading affects every Supabase project on the machine |
| D6 | Supabase plan at launch | Recommended | Pro before real users. Free projects pause after about a week of low activity |
| D7 | Firebase project and billing | **Decided** | Use the current Firebase project; no second project and no Identity Platform upgrade for now. Real SMS needs the Blaze plan; until then, use email and Firebase's fictional numbers |
| D8 | Must email users verify a phone before ordering? | Recommended | No, but a contact number is **required** at registration, because merchants and couriers call it |

**What D1 costs.** Two vendors to configure per environment, and user ids become Firebase `text` ids
instead of UUIDs. Moving login to Supabase after launch would be a real user migration.

**What we lose and do not replace:** App Check on our data, and Firestore's offline cache and write
queue. Offline, the apps will show errors instead of stale data.

## 3. Service mapping

| Firebase today | Target |
|---|---|
| Phone auth (mobile), email/password (admin) | **Stays on Firebase Auth**, both methods in all three apps |
| FCM | **Stays** |
| Firestore collections | Postgres tables + RLS + explicit grants |
| Firestore `snapshots()` | Realtime `stream()`, or ping-and-refetch (§7) |
| `runTransaction` in `claimOrder` | One conditional `UPDATE` in an RPC |
| Storage | Two public buckets |
| `sendPushNotification`, `notifyOrderStatusChange` | Order trigger → `notifications` row → `push` Edge Function → FCM |
| `autoFinishDeliveredOrders`, `autoReleaseStaleClaims` | `pg_cron`, plain SQL |
| App Check | RLS and RPC checks; Firebase's own SMS abuse checks |
| Emulator suite | `supabase start` + test accounts in the current Firebase project |

## 4. Login and identity

### How the bridge works

1. The app signs in with Firebase, by phone or email.
2. The Supabase client is created with `accessToken: () => FirebaseAuth.instance.currentUser?.getIdToken()`.
   A guest returns null and is treated as `anon`.
3. Supabase trusts that Firebase project (`[auth.third_party.firebase]`) and checks the token.

Setting `accessToken` makes `supabase.auth` throw, so email login **cannot** live in Supabase while
phone lives in Firebase. Both stay in Firebase.

**Four things that must be right:**

- **Role claim.** Supabase treats a token without `role: authenticated` as a guest. A Supabase
  Edge Function, `set-role`, adds it once per account. After sign-in, if the token has no role, the app
  calls `set-role` and then `getIdToken(true)`. The function checks the Firebase token itself (signature,
  issuer, audience, expiry), takes the user id only from that token, and sets the claim through Google's
  API. If it fails, the app shows an error; otherwise a signed-in user would silently see guest data.
- **Turn Supabase's own sign-up off** (`[auth] enable_signup = false`). Supabase Auth cannot be
  disabled, and its accounts would also count as `authenticated`.
- **One helper, `private.uid()`,** returns the token's `sub` only if the issuer is our Firebase project.
  Every policy and RPC uses it. `auth.uid()` fails on Firebase ids because they are not UUIDs.
- **Realtime tokens go stale.** In `realtime_client` 2.13.2 the heartbeat re-sends the *old* token and
  never asks for a new one; Firebase tokens last an hour. The app must
  call `realtime.setAuth(await getIdToken())` shortly before each expiry. Use a timer set from the token's
  `exp`: `idTokenChanges()` may not fire while nothing else asks for a token. On sign-out it must drop all channels.

### One user key

There are three competing user keys today: `UserApp.documentId` (a random uuid, or the phone number
for admin-created merchants), the phone, and the Firebase uid (used for drivers).

**Target:** `profiles.id` = Firebase uid, and `drivers.id` is the same value. `UserApp.documentId` and
`UserApp.uid` collapse into `UserApp.id`. The phone becomes plain contact information that nothing
authorizes on.

### The shared login

Changed on 2026-12-31: Google replaced email and password in the two mobile apps (ADR-0012). The notes on email login, verification
and reset below are history. A Google login confirms the number of its SIM at registration (Android), or verifies one by SMS
before its first order; a courier always verifies (this replaces D8).

The admin console changed on 2026-12-29: it signs in with Google only, in a pop-up window (`signInWithPopup`).

| Step | Behaviour, same in both mobile apps |
|---|---|
| Choose | Phone number or "Masuk dengan Google" |
| Phone | SMS code. `verifyPhoneNumber` |
| Google | The Google account window. `google_sign_in`, then `signInWithCredential` |
| After sign-in | `claim_profile()` returns the profile, or nothing if the person is new |

What differs is only what happens to someone new:

| App | New person | Known person without access |
|---|---|---|
| `mapalus` | Register: name, and the SIM number after a Google login | – |
| `mapalus_partner` | Courier registration (D2) | No partner and no driver: offer courier registration |
| `super_admin` | No registration | Not in `admins`: "Akun ini bukan admin", then sign out |

### Rules

- **Registration** calls `register_profile(name, phone)`. The phone is the SIM number that a Google login confirmed, or empty. The server refuses unless the token has a
  `phone_number`, or an email with `email_verified = true`. The app must refresh the token after the
  user verifies.
- **Merchant invites (ADR-0009).** The admin calls `provision_partner(...)`, which creates the partner
  and an invite holding a phone (`+62…`) and/or an email. `claim_profile()` redeems it, matching **only**
  the verified phone or verified email *inside the token*, never a value sent by the app. Otherwise
  anyone could take over a shop by typing its number. This runs on every sign-in, so it also covers
  merchants who already had an account.
- **One person, two methods.** Phone login and email login create two separate Firebase accounts, so
  order history would split. Profil gets "Hubungkan nomor HP / akun Google" (Firebase account linking). If the
  other method already has its own account, we show a message; we do not merge.
- **Admins:** a row in `admins(user_id)`, added by hand. This replaces ADR-0007's "any account that can
  sign in is an admin", which cannot survive open email sign-up.
- **Account deletion:** refused while an order is active. The app re-authenticates the user, calls
  `delete_my_account()`, then deletes the Firebase account. Profile, addresses and tokens go;
  `orders.consumer_id` becomes null, and the name, phone, note and delivery address on old orders are
  blanked, so merchants keep their totals. "Active" covers all three roles: consumer, courier and
  merchant. A consumer's own `PLACED` orders do not count: they are canceled and the merchant is told, because
  nobody else could end them. A shop with nobody left to run it is switched off.

## 5. Schema

Rule: a **real column** for anything we filter, join or authorize on; **`jsonb`** for snapshots frozen
onto an order. That keeps the Freezed models and avoids joins, which `stream()` cannot do.

| Table | Key columns | Notes |
|---|---|---|
| `profiles` | `id text` = Firebase uid, `phone`, `email`, `partner_id` | Plus the Profil fields already on `UserApp`. `phone` is contact info: not unique, not trusted |
| `admins` | `user_id` | Filled by hand |
| `partners` | `id`, `is_active`, `rating`, `location jsonb` | No push token: this table is public |
| `partner_invites` | `partner_id`, `phone` unique, `email` unique, `claimed_by` | At least one of phone/email. Admin-only |
| `products` | `id`, `partner_id` → `partners`, `price`, `weight`, `status`, `type` | Laundry services become product rows |
| `drivers` | `id text` → `profiles`, `status`, `decided_at`, `decided_by` | ADR-0008 unchanged |
| `orders` | `id`, `consumer_id`, `partner_id`, `driver_id` null, `status`, `fulfillment`, lifecycle timestamps, `total_amount`, `delivery_fee` | `jsonb`: `products`, `order_by`, `payment`, `delivery`, `voucher`, `rating` |
| `addresses` | `id`, `user_id`, `is_primary` | Partial unique index: one Utama per user |
| `vouchers` | `code` pk, `discount`, `minimum_order`, `maximum_discount`, `expires_at` | Replaces the hardcoded demo codes. Clients read only what `my_vouchers()` offers them |
| `notifications` | `id`, `user_id`, `app`, `type`, `payload jsonb`, `is_read` | `app` = consumer or partner |
| `device_tokens` | `token` pk, `user_id`, `app` | Supports several devices per user |
| `app_config` | `key` pk, `value jsonb` | `delivery_time`, `delivery_fee`, `categories`, `version_*` |

Conventions:

- Every user key is `text` and references `profiles`, never `auth.users`, which stays empty.
- Money is whole rupiah, stored as `numeric(12,0)`. Discounts, vouchers and laundry weight all produce
  fractions today, so round once, to the nearest rupiah, on each of: line total, ongkir after slot
  discount, voucher discount. Dart and SQL use the same rule.
- Times are `timestamptz`. Statuses are `text` + `check`, using the existing `@JsonValue` strings.
- `driver_id` is `null` when unclaimed, not `''`. The models already default null to `''` on read.
- `order_by` holds only id, name and phone. Today the whole profile, including email, birth date and
  push token, is copied into every order the merchant and courier can read.
- Leave out columns nothing writes: `order_count`, `total_orders`, `sold_count`. The models default them.

Indexes: `orders(partner_id, created_at)`, `orders(consumer_id, created_at)`, `orders(driver_id)`,
partial on the claim pool, `orders(status, delivered_at)`, `orders(status, claimed_at)`,
`products(partner_id)`, `notifications(user_id, created_at desc)`.

## 6. Authorization

New tables are **not exposed to the client API by default**, so each needs an explicit `GRANT` as well
as RLS. Guests browse without signing in (ADR-0003), so catalogue tables also need `anon` read.

| Table | Read | Client may write |
|---|---|---|
| `partners`, `products`, `app_config` | Everyone (inactive partners: owner and admin only) | Owner: own shop's editable columns and products. Admin: config |
| `profiles` | Self, admin | Self, editable columns only (never `partner_id`) |
| `drivers` | Self, admin | Insert self as `PENDING`; no edits, because the admin checked those details |
| `orders` | Its consumer, its merchant, its courier, admin. Unclaimed orders: `courier_pool()`, below | **Nothing.** RPC only |
| `addresses` | Self | Self |
| `device_tokens` | Self | Delete self. Added with `register_device`, because the phone may still belong to its previous user |
| `notifications` | Self | Self: `is_read`, delete |
| `vouchers`, `admins`, `partner_invites` | Nobody | Nobody |

Column limits use column-level grants (`grant update (name, location, …)`). An update that includes a
forbidden column fails completely, so the client must send only editable fields, not `toJson()`.

### Order RPCs

RLS decides *which rows*; it cannot enforce *which status change*. Each transition is one function
running a single `UPDATE … WHERE id = … AND status = <expected> AND <actor owns it>`, and it raises
an error if no row matched. The server stamps the time.

| RPC | Actor | Transition |
|---|---|---|
| `place_order` | Consumer | → `PLACED` |
| `accept_order(id, ready_minutes)`, always for a courier (ADR-0013) | Merchant | `PLACED` → `ACCEPTED` |
| `close_unpaid_order(id, reason)` (ADR-0014) | Admin | `IN_TRANSIT` or `DELIVERED` → `CANCELED` |
| `reject_order(id, reason)` | Merchant | `PLACED` → `REJECTED` |
| `cancel_my_order(id)` | Consumer | `PLACED` → `CANCELED`. The merchant is told |
| `cancel_order(id, reason)` | Merchant | `ACCEPTED`, needs driver, unclaimed → `CANCELED` |
| `claim_order(id)` | Approved courier | `ACCEPTED`, needs driver, unclaimed, and offered to them if it is due (ADR-0021) → `CLAIMED` |
| `release_order(id)` | Its courier | `CLAIMED` → `ACCEPTED`. Returns nothing |
| `mark_in_transit(id)` | Its courier | `CLAIMED` → `IN_TRANSIT` |
| `mark_delivered(id)` | Its courier | `IN_TRANSIT` → `DELIVERED` |
| `rate_order(id, …)` | Consumer, once | `DELIVERED` or unrated `FINISHED` → `FINISHED` |

**`courier_pool()`** gives approved couriers the unclaimed orders they may take (ADR-0021), with only the id, shop name, ongkir and what claiming cuts from their
balance. The
customer's name, phone, note and address become readable when the courier claims, and stop when they release.

Others: `claim_profile`, `register_profile`, `delete_my_account`, `register_device`, `redeem_voucher(code)`, `my_vouchers()` (the codes this customer can still use); admin: `provision_partner`,
`set_partner_active`, `set_driver_status`.

**`place_order` does not trust the phone's prices.** It takes product ids, quantities, destination,
slot, voucher code and the total the user saw. It recalculates from the database and fails with
`price_changed` if the rounded totals differ. Two details:

- The ongkir formula then exists in Dart and SQL. Both run `supabase/tests/pricing_cases.json`. SQL uses
  double precision on purpose: exact decimals would disagree with Dart at half a rupiah.
- The client generates the order id and must **reuse it on retry**. Today each retry makes a new id,
  so a lost response can create a duplicate order. The RPC returns the existing order for a repeated id.

These functions are `security definer` with `set search_path = ''`, an actor check inside, and
execute revoked from `public` and `anon`. Helpers such as `uid()` and `is_admin()` live in a `private` schema.

## 7. Realtime

The client's own `stream()` keeps a row that **stops matching the filter**, so a claimed order would stay in
every courier's pool, and it ends for good if its first fetch fails. Phase 2 therefore uses one helper for
every live list, `SupabaseService`: listen for a change, then run the normal query again.

| Live list | What it listens for |
|---|---|
| Orders by consumer, by merchant + date, by id; partners, products, drivers, notifications | `watch()`: changes to the table's rows |
| Claim pool, courier's own orders | `watchPings()`: ping and refetch, below |

*Ping and refetch:* the order trigger sends an empty message to a private channel (`kurir-pool` or
`kurir:<id>`), and the app re-runs its normal query (`courier_pool()` for the pool). The ping carries no order data. The app also
refetches on every (re)subscribe. This is one small helper in commons.

**Deletes** never reach a filtered listener, so the helper refetches after the app's own deletes. A delete
made on another phone shows up at the next change or reconnect.

**"Subscribed" is too early.** The server starts sending row changes a moment after it says "subscribed". The
helper refetches again when that moment comes, or changes in between would be lost.

Add `orders`, `partners`, `products`, `drivers` and `notifications` to the `supabase_realtime`
publication.

## 8. Server-side jobs and push

One pipeline replaces three send paths, including the client-side send in `placeOrder`:

```
order insert/update → trigger inserts notifications rows → webhook → `push` Edge Function → FCM v1
```

- Notifications are saved even if the phone is off. Today the consumer app saves them itself, only
  when it handles the push.
- Pool entry inserts one row per approved courier, replacing the `kurir` topic. Fine into the low
  hundreds of couriers; batch it after that.
- Two messages are new: the consumer is told when an order is accepted, and when it is rejected (with the
  reason). The merchant is also told when the courier is on the way, as CONTEXT.md says.
- Assume a failed webhook is not retried. Acceptable, because the row is still visible in the app.
- `push` removes tokens that FCM reports as unregistered.
- Cron: finish `DELIVERED` orders after 24 h (hourly); release `CLAIMED` orders after 20 min, or 20 min
  into the delivery slot if that is later (every 15 min); ask couriers again about unclaimed orders, or cancel after 3 h (every 10 min). Their notifications come from the same trigger.

That leaves **two** Edge Functions, `push` and `set-role` (§4), and **no** Firebase functions. `push`
accepts only calls carrying the webhook secret, which lives only in the database's Vault: `push` asks the
database whether it matches. The Firebase service account, which both functions use, is a function secret.
Neither is ever in the repo.

## 9. Client changes

**Commons**

- `FirestoreService` → `SupabaseService`, same method names where they survive. The SDK is **not**
  re-exported from the barrel: `User`, `Timestamp` and friends leaking out is why apps touch Firebase
  directly today.
- **Writes must throw.** `_run` swallows errors and `createOrUpdateOrder` then returns `true`. A
  rejected order would show the success screen.
- **`TimestampToDateTimeConverter`** returns a raw `DateTime` from `toJson`, which cannot be JSON-encoded.
  Emit `toUtc().toIso8601String()` and read back with `.toLocal()`. Apply it also to `Payment.createdAt`
  and `UserNotification.timestamp`: without a UTC offset, times shift by 8 hours in Manado.
- **`AuthRepo` (new)** is the only file that imports `firebase_auth`: phone, email, password reset, email
  verification, linking, sign-out. The three apps stop calling `FirebaseAuth` directly.
- `UserRepo` keeps the profile only. It uses `user.phoneNumber!` throughout, which would crash for every
  email user. One listener replaces the two debounced ones.
- **Shared sign-in flow:** the controller and state move to commons. The mobile apps share one screen;
  `super_admin` keeps its own look (ADR-0007, decision 3) on the same controller.
- `OnlineStorageService`: paths become `<partner_id>/<name>.jpg` so policies can check the folder.
  Replacing a file needs insert, select *and* update policies. Append `?v=<time>` to the saved URL or
  phones keep showing the old image.
- `NotificationService` and `PostNotificationRequest`: delete.
- Delete rather than port: `getUser`, `checkPhoneRegistration`, `getAppKeys`, `getAppAnnouncement`,
  `getOrderStream`, `readOrder`, `readUserOrders`, `updateOrder`, `readProducts`,
  `getUserNotifications`, `getUsersInfo`, `queryUsersInfo`, `createDeliveryModifiers`
  (on `FirestoreService`), plus the repo methods that only wrap them.

**`mapalus`**: shared sign-in, account linking in Profil, `main.dart`, order placement and rating → RPCs, laundry merchant step, stop saving
notifications from the push handler.

**`mapalus_partner`**: shared sign-in, `partner_auth_notifier`, `kurir_controller`, both order controllers → RPCs,
allow accounts with a driver but no partner, remove the `kurir` topic.

**`super_admin`**: sign-in gains phone OTP, `admin_auth` checks `admins`, partner creation →
`provision_partner` with phone and/or email, driver decisions → `set_driver_status`.

**Config:** `--dart-define-from-file` with the Supabase URL and publishable key, and the
existing Firebase config. The `useFirebaseEmulator` branch disappears. Update
`run_app.sh` and `melos.yaml`. Android debug builds need cleartext HTTP allowed for the local stack.

**Keep `firebase_messaging` at 16.x.** Version 17.2 needs Flutter 3.44; the repo pinned 3.41.9 then.

## 10. Phases

| Phase | Work | Size | Done when |
|---|---|---|---|
| **0. Prove the bridge** | Hosted Supabase project (created, Singapore). `set-role`, third-party auth config for the current Firebase project, ADR-0012 | S | On a throwaway table: a phone user and an email user each see only their own row, a guest and a Supabase-issued account see none, and realtime still works after 70 minutes |
| **1. Database** | `supabase init`, schema, grants, RLS, RPCs, triggers, cron, seed, pgTAP tests | **L** | Tests pass for every actor × every table and transition, including the *denied* cases |
| **2. Commons** | Service swap, `AuthRepo` and shared sign-in, converter, storage, realtime helper, model id change, `melos gen` | **L** | Commons analyzes clean; unit and ongkir parity tests pass |
| **3. Apps** | Consumer, partner, admin; shared login, laundry and courier fixes | **L** | Both login methods work in all three apps; golden tests pass |
| **4. Push** | `push`, device tokens | M | On real devices, each order event reaches the right person once |
| **5. Cut over** | New integration tests, delete old Firebase parts, docs | M | One test covers place → accept → claim → deliver → rate; only Firebase Auth and FCM remain |

**Phase 0 status (2026-12-23)**

- Done on the hosted project: `private.uid()`, the temporary `bridge_check` table, `set-role` deployed,
  Supabase's own sign-up off.
- Checked: with simulated tokens, each user sees and writes only their own row; another Firebase project, a
  Supabase account and an empty user id see nothing. Live: guests are refused, Supabase sign-up is refused,
  and `set-role` refuses missing and forged tokens.
- Checked with real Firebase email logins (`tool/bridge_check`): refused before `set-role`, accepted after;
  each user sees only their own row, cannot write another's, and gets only their own realtime changes.
- Manual setup, needed again for any new environment, because the CLI cannot do it:
  1. Supabase dashboard → Authentication → Third-Party Auth → add Firebase, project id `mapalus-a26af`.
  2. A service account with *Firebase Authentication Admin* (and, since Phase 4, FCM); its JSON key stored as the Edge Function
     secret `FIREBASE_SERVICE_ACCOUNT`.
- Checked with a Firebase test phone number: phone login works the same as email.
  Number and code are in `supabase/.env.test`, which git ignores. Delete the number in Firebase before launch.
- Checked after 70 minutes: the database still accepts the user, and realtime keeps working **if the app
  passes the renewed token**. Without that it stops at the hour.
- **Phase 0 is done.** Recorded in ADR-0012; the test table and `tool/bridge_check` are removed.
- Left over in Firebase, delete by hand: two test accounts whose email starts with `bridge-check-`.

**Phase 1 status (2026-12-23)**

- Written: three migrations (`schema_and_access`, `account_and_order_steps`, `notifications_and_timers`),
  `supabase/seed.sql`, and `supabase/tests/`. **Applied to the hosted project.**
- Checked locally, on the same Postgres version as hosted: 258 tests, including every order step × every kind of user × every order state. Four
  rules broken on purpose were each caught. Two couriers racing for 300 orders: each claimed once. Eight
  identical orders sent at once made one. 5,000 random delivery fees: SQL matches the app's
  own Dart formula on all. Rounding and voucher maths are compared only inside the test, because the app
  does not round yet.
- Checked on hosted: the same 258 tests (through the API, all undone), and one whole order with three real
  Firebase logins: register, order, accept, claim, deliver, rate, delete account. The courier received the
  live pings; the merchant and consumer could not join courier channels. Guests can read only the catalogue.
- Security advisor: 17 warnings that signed-in users can call our functions, and 3 notes about tables nobody
  can read. Both are intended.
- Run it: `supabase db start`, then `supabase test db`. Mapalus has its own ports (5632x), so it can run
  beside other projects. `supabase db reset` rebuilds it with sample data. Reset
  first if it has been running for days: realtime's daily partitions run out and the ping tests fail.

**Needed before anyone can order**

- **Delivery fee: set.** Starts at Rp 2,000 per started km plus Rp 1,000 per started kg (decided 2026-12-23),
  in the first migration. Change it later in `app_config`, key `delivery_fee`.
- **First admin: added** on hosted. Add others by inserting their Firebase uid into `admins`; since
  2026-12-29 it must be the uid of a Google login. Never use the test
  phone number: its code is fixed.
- **Vouchers.** None are created. Each customer can use a code once.

**Open rules**

- **A merchant who deletes their account** gets the shop back by signing up again with the same phone or
  email, because the invite becomes usable again. The shop itself stays switched off until an admin acts.

**Orders no courier takes** (decided 2026-12-23): couriers are asked again every 10 minutes during operating
hours, until one claims it or the merchant cancels. After 3 hours it is canceled automatically and both sides
are told; the 3 hours start when the merchant accepts, or at the delivery slot if that is later, so an order for
tomorrow is not canceled overnight. A courier who claims and releases does not restart them. No switch to self-delivery. The merchant is told once that nobody has taken it. The partner app has the "Batalkan" button for this.

**Phase 2 status (2026-12-24)**

- **Shared package moved to Supabase.** New: `SupabaseService`, `AuthRepo`, `AppException` (error texts in
  Indonesian), `shared/pricing.dart`, `signing/` (controller and state), `initSupabase()`. Every failed or
  refused write now throws; before, it looked like a success.
- **One more migration**, also on hosted: buckets `partners` and `products` (JPEG, 5 MB, a shop writes only in its
  own folder), `is_admin()`, and the `categories` setting.
- **Checked locally:** 265 database tests; 14 tests running the real repos with seven users at once (orders,
  courier race, images, cut connection, app in background, sign-out, account deletion); 54 unit tests, which
  include the shared price cases.
- **Checked on hosted:** the same 265 database tests, and the shared code with a real Firebase phone login: shop
  invite, images, live products, an order whose total matched, account deletion. Test rows were removed.
- **Not checked:** real SMS, the web reCAPTCHA, verification and reset emails, and linking a second login. They
  need the running apps.
- **Not built:** the shared sign-in *screen*. Only its controller and state exist; build the screen in Phase 3
  with the apps' routing and golden tests.
- **Removed early** (planned for Phase 5), because they no longer compile or work: `cloud_firestore`,
  `firebase_storage`, the emulator switch, and the emulator helpers in `testing/`. Also deleted
  because nothing used them: five models (`Announcement`, `AppKeys`, `UsersInfo`, `DataMock`,
  `StreamDataWrapper`) and the request classes of the old service. The apps' four integration tests used the
  emulator helpers and need rewriting (Phase 5).
- **Run the repo tests:** `supabase start -x gotrue,imgproxy,mailpit,postgres-meta,studio,edge-runtime,logflare,vector,supavisor`,
  then in the commons folder `SUPABASE_LOCAL=http://127.0.0.1:56321 fvm flutter test test/supabase_stack_test.dart`.
  Without that variable they are skipped. If the start fails on `postgrest:v17.2`, delete
  `supabase/.temp/rest-version` and start again: `supabase link` pins a version with no public image.

**Phase 3 status (2026-12-24)**

- **All three apps run on Supabase** and share one login: phone OTP, or email and password. The two phone apps use
  the shared screen (`signing/sign_in_screen.dart`); the console draws its own on the same controller.
- **Consumer.** A laundry order goes to a laundry the user picks. Prices use the shared rounding. `price_changed`
  shows the new total and asks again. Saved addresses, notifications and "Hapus akun" use the database.
- **Partner.** Couriers sign up without a shop. The chosen mode is kept per account. Only the order's own merchant
  sees its buttons, and "Batalkan" is there while no courier has taken the order.
  "Hapus akun" is in Pengaturan for every mode, and warns merchants about their shop.
- **Admin.** Only accounts in `admins` get in; before, anyone who could sign in did. A new shop invites a phone or
  an email. Numbers that failed to load show "—", not 0.
- **Failed reads and writes show an Indonesian message** instead of looking like success.
- **Removed:** the emulator scripts in `melos.yaml` and the emulator parts of the four integration tests. The smoke
  tests now only check that each app starts signed out. A real order test is Phase 5.
- **Checked in the running apps against the hosted project** (Android emulator, Chrome), with the Firebase test number:
  phone login in all three apps; a courier signing up without a shop and the screen changing by itself on approval; a
  shop invite taking effect on the next start; a laundry order with the right shop, weight and total; the merchant
  accepting it and canceling with "Batalkan"; order history and notifications. The console turned a non-admin away
  and refused a wrong email login.
- **Checked only by tests:** price changes, rating, "Hapus akun", the courier claiming and delivering in the app.
- **Not checked:** a successful email login, verification and reset emails, real SMS, a real admin inside the
  console, iOS, and `melos run it:admin` (needs chromedriver).
- **Before the console goes online:** add its domain in Firebase → Authentication → Settings → Authorized domains,
  or phone login fails there.
- **Already there before, all fixed since:** "Lihat pesanan saya" and "Saya sudah punya akun" both open the home page;
  the home page's "Belum ada riwayat" is fixed text; merchant dashboard cards do not open the order (the Orders tab
  does); Pengaturan, Profil and the payment screen show some made-up rows.
- **Four golden tests failed on this machine, also on the old commit** (fixed 2026-12-25)**:** `account_settings`, `home` and `orders`
  (consumer) and `dashboard` (partner), by 0.07 to 0.23% of pixels. The new screens are byte for byte the same as
  the old commit's, so this is how the machine draws text. The images were not regenerated.

**Phase 4 status (2026-12-24): works end to end on Android; not set up on iOS**

- **Sending.** A trigger on `notifications` makes one `pg_net` call per statement to `push`, which sends to each of the
  person's phones and deletes only tokens FCM calls `UNREGISTERED`. A failing push never fails the order.
- **The switches in the consumer app** (`notify_orders`, `notify_promo`) mute only the consumer app, never a shop or
  courier using the same account.
- **Repeated notices** ("Pesanan baru" every 10 minutes to couriers) replace each other on the phone.
- **Phones** (`PushService` in commons). The address is registered after sign-in, then the app asks for permission. On
  sign-out the phone drops its address, and tries again at the next start if it was offline. A tap opens the order,
  or the pool for a courier. The two unused topics are gone, and so is the consumer's version check, whose only
  effect was to switch notifications off.
- **Hosted:** migration applied, `push` deployed; it refuses a missing or wrong secret. `set-role` on hosted is still
  the version from before its Google login code moved to `_shared/google.ts`; the behavior is the same.
- **Setup for a new project:** (1) in Google Cloud IAM, give the account whose key is in `FIREBASE_SERVICE_ACCOUNT` (now
  `firebaseauth@…`) the role *Firebase Cloud Messaging API Admin* (`roles/firebasecloudmessaging.admin`) next to
  *Firebase Authentication Admin*; it took a few minutes to apply. (2) Run the two `vault.create_secret` lines at the
  top of `…_push.sql`.
- **Tested:** 277 database checks, 9 for the functions, 4 for `PushService`, and a trial on the hosted project with the
  Android emulator:
  - One notice per event and app: consumer with the app open, in the background and closed; partner open and in the
    background.
  - A tap opens the order (consumer open, in the background and closed; partner in the background and closed) or the
    courier list (partner open).
  - Three courier requests for one order left one notice.
  - After signing out of the consumer app, the next push reported `dead: 1`, the row was gone and nothing was shown.
    Signing in again registered a new address.
- **Icon:** `ic_notification` is the mark from the logo. Android draws the launcher icon as a white square there.
- **Known limits:** Android bundles several notices of one app; tapping the closed bundle only opens the app. If the
  consumer's connection is dead at the tap, it waits up to 20 seconds, then shows the notification list.
- **Not covered:** iOS, which needs an APNs key first (B2 in [REMAINING_WORK.md](REMAINING_WORK.md)). A failed send is not retried.

**Review fixes (2026-12-24):** `…_review_fixes.sql` changes the two timers, account deletion and the courier grants.
Applied to hosted.

**Courier pool (2026-12-24):** `…_private_courier_pool.sql` hides the customer from couriers until they claim.
Applied to hosted. A partner app from before it shows an empty pool.

**Later migrations:** `…_customer_cancel_order.sql`, `…_drop_birth_date_and_gender.sql` and
`…_voucher_once_per_customer.sql` are also applied to hosted (checked 2026-12-25).

**Console (2026-12-29):** `…_admin_edits_couriers.sql` lets an admin edit a courier, and `…_paged_lists.sql` has the balance
list and the order index for lists that load in parts. Applied to hosted.

**Long lists in the apps (2026-12-29):** `…_paged_app_lists.sql` has the courier's Riwayat. Applied to hosted.

**Withdrawals (2026-12-30):** `…_withdrawals.sql` has the requests of couriers and shops, their four functions and the notices (ADR-0019).
`…_withdrawal_hold.sql` takes the amount when it is asked for. Both applied to hosted on 2026-12-30.

**Top-ups (2026-12-30):** `…_top_up_requests.sql` has the requests of couriers, their three functions, the notices and the private bucket for the
proof (ADR-0020). `…_courier_bank_account.sql` adds the bank account to a courier's record. `…_shop_top_ups.sql` lets shops ask too.
All three applied to hosted on 2026-12-30.

Phase 1 can start alongside Phase 0: pgTAP tests set the token claims directly and need no real login.
Phases 2 and 3 land together, because commons and the apps do not compile apart.

**Testing changes shape.** The Firebase Auth emulator issues *unsigned* tokens and Supabase only accepts
signed ones, so ADR-0011's emulator approach cannot work. Tests use the current Firebase project instead:
fixed email accounts for automated runs, Firebase's fictional phone numbers for OTP. Tests that log in
therefore need internet. **Before launch**, delete every test account and fictional number, or create a
separate production project: a fictional number is a login with a fixed code.

**Phase 5 clean-up**

Status (2026-12-24): **done in the repository. The Firebase project itself is not cleaned yet.**

- **Also removed:** the partner Xcode step that uploaded Crashlytics symbols, and `ios/firebase_app_id_file.json`, which
  nothing else used. The step needs the `flutterfire` tool and the Crashlytics pod, which the project does not have,
  and it stopped the iOS build here. It was the last reader of `firebase.json`.
- **iOS:** both `Podfile.lock` pinned a Firebase too old for the current packages, so pods could not install. They are
  regenerated, and both Podfiles build every pod for iOS 15, the lowest Xcode 27 accepts.
- **Order test:** `melos run it:order` takes one order through the real screens of both apps on a device: order,
  accept, claim, deliver, rate. It uses the local database and replaces the Firebase login and push, so it does not
  cover those two. It replaces the test-helper item below.
- **Checked:** analysis, all tests (of the four golden tests above, `orders` and `dashboard` still fail by 0.13 and
  0.07%; the images of the other two were updated), Android debug builds, iOS debug device builds without signing,
  and the console's web build. **Not checked:** release builds and running on iOS. An iOS
  simulator build fails with Flutter 3.41.9 and Xcode 27.3, because Flutter calls `lipo` in a way it now refuses.

The original list:

- Repo: delete `firestore.rules`, `firestore.indexes.json`, `storage.rules`, `firebase_emulators.dart`,
  and the four old functions in `functions/index.js`. Remove `cloud_firestore`, `firebase_storage`,
  `firebase_app_check`. Delete the rest of `functions/`, `.firebaserc` and
  all three `firebase.json` too. **Keep** `firebase_core`, `firebase_auth` and `firebase_messaging`.
- Firebase project: delete the old functions, Firestore data and storage files. Delete existing auth
  users too, for a clean start.
- Test helpers: `emulatorLogin` → email sign-in with a test account; `seed.dart` → `supabase/seed.sql`;
  `clearEmulator` → `supabase db reset` before the suite.
- Docs: supersede ADR-0007 (decision 2), ADR-0009 and ADR-0011. Update CLAUDE.md, README and CONTEXT.md.

## 11. Existing bugs this work exposes

1. **(Fixed) Laundry orders reach nobody.** The laundry step builds a product with id `laundry-service` and no
   `partnerId`, so the order has an empty merchant. Its weight is also entered as 1 gram per kg, so the
   weight part of ongkir is too low.
2. **(Fixed) Courier-only accounts cannot sign in.** Both partner sign-in paths reject accounts without a
   `partnerId`.
3. **(Fixed) Merchants are never told about new orders.** `Partner.fcmToken` is only written by
   `updatePartnerMetaData`, which nothing calls.
4. **(Fixed) "Hapus akun" leaves the profile behind.** It deletes `users/<phone>`, but self-registered users
   are stored under a random uuid.
5. **(Fixed) Anyone can send push notifications.**
   `sendPushNotification` has no auth check, and its URL ships inside the app. It can target any topic, including all consumers. The deployed copy was
   deleted on 2026-12-25.
6. **(Fixed) Ratings are never added up.** CONTEXT.md says they feed the partner and driver scores; no code
   does it. `rate_order` can, in one statement each.
7. **(Fixed) The consumer app checks the partner app's version** (`checkIfLatestVersion(false)`).
8. **(Fixed) The admin console may be open to anyone.** It accepts any account that can sign in, and Firebase lets
   anyone create an email account unless that is switched off. Checked 2026-12-23: email login is on, and
   sign-up appears open (a too-short password was refused as too short, not as "sign-up disabled").

## 12. Risks and unverified points

- **SMS cost:** $0.34 per code to Indonesia, first ten per day free
  ([Google](https://cloud.google.com/identity-platform/pricing)). 1,000 phone logins cost about $340, so
  keep people signed in and offer email clearly. Email login has no per-login charge.
- **SMS abuse:** restrict SMS to Indonesia in the Firebase console and set a budget alert. Firebase also
  caps a number at 5 codes per 4 hours. The exact region setting was not checked.
- **Monthly users:** Supabase includes 50,000 externally authenticated users on Free and 100,000 on Pro,
  then $0.00325 each.
- **Phone login for admins:** the console itself takes only Google (2026-12-29), but `is_admin()` checks the uid and
  not how the person signed in. An admin account that also has a phone or password can still reach admin data with
  those, outside the console. Keep admin accounts Google only.
- **`set-role` runs only on an account's first sign-in**, so an outage blocks new users, not existing ones.
- **Test and real users share one Firebase project** until launch. Fine while unreleased; see §10.
- **Real SMS:** Firebase's pricing page lists phone auth as not available on the free plan. Whether the
  current project already has billing was not checked.
- **Local stack:** the tests sign their own local tokens. Whether it accepts real Firebase tokens was not tested.
- The deployed Firebase rules were not checked. The repo only contains the emulator ones.

## 13. Not in scope

Intercity trip backend, voucher issuance, courier payouts, live tracking, server-side product search,
App Check replacement, merging two existing accounts, offline mode, and `supabase_flutter` v3 typed queries.
