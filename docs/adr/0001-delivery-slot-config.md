# Delivery-slot config: single keyed-map doc + client default floor

## Status

accepted

## Context

Delivery slots ("Antar sekarang" / "Antar nanti") are driven by Firestore. The
old shape was a single doc `delivery_time/-env` holding `{ deliveries: [ … ] }`
— a positional array of slots, each repeating its own `id`/`name`, gated by one
`available` flag. The `-env` doc id was a placeholder that was never populated
(or got deleted), so `getDeliveryTimes()` returned `[]` and **both tabs silently
went dead** with no floor.

## Decision

- **Single global config doc** at `delivery_time/config` (single region / single
  env — one Firebase project per flavor already separates environments). Drop the
  `-env` id.
- **Slots as a keyed map**, not an array — keyed by the slot enum
  (`now`/`morning`/`noon`/`afternoon`); the key *is* the identity. Plus a single
  global `operating_hours: {open, close}` band.

  ```json
  {
    "operating_hours": { "open": "08:00", "close": "19:00" },
    "slots": {
      "now":       { "enabled": true, "discount": 0 },
      "morning":   { "enabled": true, "discount": 0.10, "start": "08:00", "end": "11:00" },
      "noon":      { "enabled": true, "discount": 0,    "start": "11:00", "end": "15:00" },
      "afternoon": { "enabled": true, "discount": 0.05, "start": "15:00", "end": "19:00" }
    }
  }
  ```

- **Split the overloaded `available` flag** into *aktif* (`enabled`, a static
  admin kill-switch, stored) and *buka* (`open`, derived from the clock against
  the window, never stored). A slot is selectable only when both hold. `now`'s
  *buka* derives from `operating_hours`. This is what stops a never-reset flag
  from producing dead tabs.
- **Config schema ≠ runtime/persisted model.** The repo translates the keyed-map
  config into the existing `DeliveryTime` runtime objects and synthesizes `now`'s
  window from `operating_hours`, keeping `DeliveryTime`/`OrderDelivery` snapshot
  shapes frozen — no migration of historical orders.
- **Hardcoded client default as the resilience floor.** When the doc is
  missing/unparseable the repo returns a built-in sane default (4 standard slots,
  `08:00–19:00`, all enabled) **and logs a warning** via `ScopedLogger`. Firestore
  overrides the default when present. The feature is never fully dead; a missing
  doc becomes a log line, not weeks of silent breakage.

## Considered options

- **Slots as array** (status quo) — positional fragility, duplicated ids; rejected.
- **Sub-collection, one doc per slot** — N reads, no atomic snapshot, overkill for
  4 fixed slots; rejected.
- **Make `DeliveryTime.start/end` nullable** to mirror `now` having no window —
  forces null-guards everywhere and null-tolerant parsing of historical orders;
  rejected in favour of synthesizing `now`'s window in the repo.
- **Firestore-only, no client default** — repeats the original silent-death bug on
  any future delete; rejected.

## Consequences

- Admin edits the keyed map; the array-index footgun is gone.
- Driver-presence gating of `now` is deferred — when added, it's a live override on
  the `now` slot's *buka*, not a schema change.
- The real `delivery_time/config` doc must be seeded so production runs on real
  data rather than the fallback floor.
