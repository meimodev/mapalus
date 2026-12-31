# Orders that wait for an answer ring like an alarm

Every new order gave every courier the same quiet notice. For "Antar sekarang" that is too slow: the customer is waiting, and
the courier's phone is in a pocket. A shop had the same problem with every new order: one notice, easily missed in a kitchen,
and nothing after it.

**For whom a courier's order rings, how long and how often is replaced by [ADR-0021](0021-courier-dispatch.md).** How it rings still holds, and
all of it for a shop.

## Decision

For both:

- **The push has no text for Android to show.** The app is woken and rings itself: only so can it use the alarm volume, repeat,
  and open over the lock screen. The message expires after 45 seconds, so a phone that comes online later stays quiet.
- **It rings for 45 seconds, one order at a time, each order at most every 3 minutes** until it is answered. The jobs run
  each minute. For couriers only during operating hours.
- **Only the alarm shows over the lock screen**, and nothing of the customer. `MainActivity` allows it for that one intent and
  covers what the app showed before.
- **It has a ringtone of its own**, `order_alarm.m4a`: a kolintang, the wooden xylophone of Minahasa, so that it is known at
  once from any other alarm. Four bars, played twice, without the bass a phone speaker cannot give. Made with Lyria 4 (Google).
- **On vibrate the app sounds the alarm itself.** Samsung keeps a notification silent then, even one on the alarm volume
  (seen on a Galaxy A54, Android 17). `AlarmSound` plays the ringtone for as long as the notification is there,
  unless Android already does or there is a call. A phone set to silent stays silent. With the app closed and the phone in
  use, Android pauses the app after about 24 seconds, and the rest only vibrates. Check this again before `targetSdk` 37,
  which mutes sound from the background.
- **It rings before a service is chosen too**, as after a new install: the database already counts that courier as on duty.
  Taking the order chooses "Kurir". Only someone working as a shop is not rung for a delivery.
- **The app says whether it can ring** when it registers the phone (`device_tokens.rings`). An older version gets the usual
  notice, because it would show nothing at all for a push without text.

For a courier:

- **"Antar sekarang" rings, a later slot waits in the queue.** Antrean holds only orders for later.
- **It rings only for who can take it**: on duty ("Siap terima pesanan", off until switched on), without a trip, with
  enough balance, and who did not decline it. The first to take it has it; nobody is assigned.
- **No answer is not a no.** Only "Tolak" stops the ring for that courier, and so does letting the order go again. The order
  stays on the Dashboard in every case.
- **Taking the order asks to unlock**, because the trip shows the customer.

For a shop:

- **Every new order rings, also one for a later slot**: the shop must answer it either way.
- **Only while the shop is open** ("Toko buka" and its hours). An order that comes in while it is closed gives the quiet notice
  and rings at opening, so nobody is woken at night. A shop that is open without hours of its own (always, or by hand)
  rings only during operating hours.
- **It stops when the order is accepted, rejected or canceled**, on any phone of the shop, or after a day. The next waiting
  order rings right after an answer.
- **Accepting does not ask to unlock**, since another order may ring next. Rejecting needs a reason, so the ring stops and
  there are 3 minutes to choose one.
- **It rings in every mode of the app.** Someone who is also a courier still has a shop to answer for.

## Consequences

- If nobody is on duty, nobody is told. The merchant still hears "Belum ada kurir" after 10 minutes.
- On a phone that is in use, Android shows a ringing banner instead of the full screen. That is Android's rule.
- Android 14 and newer needs the permission for full-screen notifications, asked when the courier's switch goes on. While it is
  missing, a card on the Dashboard of a shop, or of a courier on duty, asks for it. Google Play wants a
  declaration for `USE_FULL_SCREEN_INTENT`. Without it there is only the banner.
- A phone that stops apps in the background, as some brands do, may not ring. Nor does one where the app was force-stopped.
- The alarm is Android only, like the partner app.
