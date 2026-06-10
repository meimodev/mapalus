# currentUserProvider is the single reactive source for the signed user

## Status

accepted

## Context

"Who is signed in" was read two incompatible ways across the consumer app:

- **Reactive** — `currentUserProvider` (`CurrentUser`), seeded synchronously from
  local storage via `UserRepo.signedUserOrNull` and then tracking
  `UserRepo.userAppStream`. `null` ⇒ Tamu (guest). This is the source the login
  gates already read at tap time (see [ADR-0003](0003-deferred-login-gates.md)).
- **Snapshot** — each account-bound screen called `UserRepo.getSignedUser()` from
  inside its own `autoDispose` `FutureProvider` (`HomeNotifier`,
  `AccountSettingsNotifier`) and held a private copy of `UserApp` in state.

This duality produced the two reported bugs:

- **Refetch / loading flash on every tab switch.** `MainHomeScreen` hosts the four
  tabs in a `PageView` + `jumpToPage`; off-screen pages fall outside the cache
  extent and are disposed. Revisiting a tab rebuilt its `autoDispose` notifier, so
  `build()` re-ran `getSignedUser()` — an `async` call that flips the screen to
  `AsyncLoading` and (in `HomeNotifier`) re-fired a Firestore `updateUserMetaData`
  write on every stream emit. The user saw their data "refetch" each navbar tap.
- **Logout looked like a no-op on these screens.** They snapshot the user once in
  `build()` and never watch the stream, so a sign-out that flipped
  `currentUserProvider` to `null` left their private copy stale until an explicit
  `invalidate`. (Compounded by a separate `Debounce` defect in `signOut` that
  swallowed the `add(null)` emit entirely; fixed alongside this decision.)

## Decision

- **`currentUserProvider` is the only source screens read for displaying the signed
  user.** Display reads use `ref.watch(currentUserProvider)`; UI code does not call
  `getSignedUser()`.
- **Per-screen notifiers own only their own extra data**, never the user.
  `AccountSettingsNotifier` keeps `currentVersion`; `HomeNotifier`/`HomeState`/
  `homeProvider` had nothing left to own and were deleted (`home_screen` watches
  `currentUserProvider` directly).
- **The sign-in metadata write lives at the data boundary**, not the UI:
  `updateUserMetaData` is fired once, `unawaited`, from `UserRepo._signing` — not on
  every UI stream emit.
- **`getSignedUser()` / `signedUserOrNull` remain legal for non-display, tap-time
  reads only** — the login gates (`requireLogin`) and one-shot side effects like the
  notification persistence in `MainHomeNotifier`. The boundary is: *reactive display
  → provider; imperative decide-at-tap → snapshot.*

## Consequences

- Tab switches reuse the provider's cached value. Because `CurrentUser.build()` is a
  **synchronous** local read, there is no `AsyncLoading` flash and no Firestore hit
  on revisit — the refetch class of bug is gone.
- Logout (and sign-in) propagate reactively: every screen watching the provider
  updates the moment the stream emits, so the manual `invalidate` /
  `notifyUserHasChanged` pokes were removed.
- Trade-off accepted: the per-tab notifiers stay `autoDispose` (not `keepAlive`).
  Correctness no longer depends on keeping them alive, because the shared user state
  lives in one provider seeded from local storage. Any future *async* per-tab data
  must not gate the whole screen on its loading state, or the flash returns by
  another door.
