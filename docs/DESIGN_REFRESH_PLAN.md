# Design refresh: all-sans type and light mode

Status: agreed, 2026-12-27. All 7 phases are done.
Preview: open `design/type-and-light-preview.html` in a browser (needs internet for the fonts).

## Goal

1. No serif anywhere. **Akrab** pairing: Gabarito for display text, Figtree for everything else.
2. A light mode in the customer app, the partner app (shops and couriers) and the admin console.
   The user chooses **Ikuti sistem**, **Terang** or **Gelap**.

Not in scope: new layouts, new icons, new spacing or radii, light Google Maps styling (the map is
already light in both modes).

## What comes from the design skill

Taken from `design-taste-frontend`:
- Two faces with fixed jobs, never a third, and at most four font files.
- Plus Jakarta Sans goes too: the skill rules it out as overused. Gabarito + Figtree is one of its own pairings.
- No text weight above SemiBold.
- One accent color, used mainly as a fill, with 4.5:1 for text and 3:1 for controls.

Left out: its page layouts, section plans and browser checks, which are for websites, and its 13px
minimum text size, because the apps use 11 and 12px labels and raising those would change layouts.

## Decisions

| Decision | Choice | Status |
|---|---|---|
| Fonts | Gabarito + Figtree | Decided 2026-12-27 |
| Mode on first start | Ikuti sistem | Decided 2026-12-27. Phones already set to light will switch on update |
| Admin console | Included, last | Decided 2026-12-27 |

## Type

Two faces, each with one job. Never a third.

| Face | Weights bundled | Used for |
|---|---|---|
| Gabarito | SemiBold (600) | Screen titles, greeting, shop and dish names, balance and earnings |
| Figtree | Regular, Medium, SemiBold | Body, labels, buttons, prices in rows, headings h1 to h3 |

- **Sizes and line heights stay as they are.** Measured in Chrome at 28px, Gabarito 600 is within 4%
  of the width of Fraunces 300. At 14px, Figtree is 5 to 9% narrower than Plus Jakarta Sans.
- Display weight goes from 300 to 600. Letter spacing goes from -1.2 / -0.8 to -0.5 / -0.4.
- Amounts use tabular figures. Both faces support them, but not by default, so the balance,
  earnings and price styles must switch them on.
- Bold (700) text, such as h1, becomes SemiBold (600). That keeps it to four files.
- google_fonts picks a file per weight. `copyWith(fontWeight:)` on a display style does not load
  another file. Each weight that is used needs its own style, or `.w400`, `.w500` or `.w600` on a
  Figtree style, which load the right file.
- Bundle the files once in `mapalus_flutter_commons` instead of once per app. This also stops the
  console downloading fonts at runtime. Include the licence file of each font (OFL).

## Color

Dark values do not change. The light values below reach at least 4.5:1 for all text on all four
grounds, except `inkDim` (disabled text).

| Token | Dark (today) | Light |
|---|---|---|
| canvas | `#1A1B1F` | `#F4F4F2` |
| surface | `#2C2E33` | `#FFFFFF` |
| surfaceAlt | `#34363C` | `#ECECE9` |
| surfaceHi | `#3D4046` | `#E2E2DE` |
| border | `#3A3D44` | `#DDDCD7` |
| borderStrong | `#4A4E57` | `#8F8C84` |
| overlay | black 55% | black 40% |
| inkHi | `#F5F2EC` | `#1C1B19` |
| ink | `#D7D3CB` | `#45433E` |
| inkLo | `#9A968D` | `#65625B` |
| inkDim | `#6A675F` | `#8F8C84` |
| brand (fills only) | `#F59500` | `#F59500` |
| onBrand | `#1A1206` | `#1A1206` |
| success | `#46C28C` | `#0F6843` |
| warning | `#F0B429` | `#7D5700` |
| danger | `#E5484D` | `#B3242A` |
| info | `#7AA2F7` | `#2C57B8` |

Soft tints use the same color: 14% in dark (today), 12% in light. `brandSoft` stays 14% in both.
Colored text on its own tint reaches 4.5:1 on canvas, surface and surfaceAlt. Do not put it on surfaceHi.
Tokens not listed (`brandHi`, `brandLo`, `brandRing`, `white`, `black`) keep one value in both modes.

New tokens:

| Token | Dark | Light | Why |
|---|---|---|---|
| brandInk | `#F59500` | `#8F5200` | Amber as text, icon, switch, checkbox, focus border, spinner or dot. Amber on white is only 2.3:1 |
| sheet | `#34363C` | `#FFFFFF` | Dialogs and bottom sheets use `surfaceAlt` today, which would look grey in light |
| paper | `#F5F2EC` | `#FFFFFF` | The order slip uses `inkHi` as paper today and would turn black |
| onPaper | `#1A1B1F` | `#1A1B1F` | Text on that slip |

A filled amber button keeps `brand` in both modes. Its label is 8.1:1, which identifies the button.

## How it is built

A `ThemeExtension` holds the colors and the text styles made from them. Screens read them through
the context:

- `BaseColor.surface` becomes `context.colors.surface` (about 1,000 places)
- `BaseTypography.body` becomes `context.text.body` (about 390 places)
- `BaseColor` and `BaseTypography` are then deleted, so a missed place does not compile

Rejected: keep the static names and swap one global palette. It is a smaller diff, but `const`
widgets do not rebuild when a static value changes, so parts of an open screen would keep the old
colors with no error.

## Phases

One pull request each. Fonts and colors never change in the same one. `./check.sh` must pass before
each merge.

### 1. Clean up and make the tests trustworthy (done)

- Load the real fonts in both `large_text_test.dart` files. They look for text that overflows, but
  do not load the fonts first.
- Add dark golden images for the riskiest screens. There are only four today and none for the console.
  Customer: food list, order summary, order result, order detail. Partner: order detail, courier
  dashboard, settings. Console: orders.
- Delete unused widgets and their exports: `card_order`, `checkbox_widget`, `chip_category`, the
  three `shimmer_*` cards, `input_search_widget`, the single selection, date and time picker dialogs,
  the dropdown and binary option inputs, `mDarkOverlay`; in the customer app `CardMenu`,
  `CardUserInfoWidget`, `CardDeliveryAddress`.
- Keep `FoodScreen` and the intercity and driver screens. They are unreachable, but look like planned features.

Done when: analysis passes after the deletions, the overflow tests pass with real fonts, and the four
existing golden images have not changed.

### 2. Fonts (done)

- Bundle the four files in commons; remove Fraunces and Plus Jakarta Sans from both apps.
- Change `base_typography.dart`, the text theme in `base_theme.dart` and the console's
  `admin_theme.dart`.
- Turn off runtime font downloads in all three `main.dart` files, so that a missing weight shows up in testing.
- Redraw the golden images and look at each one.

Done when: a search finds no `fraunces` or `plusJakarta` in code, and the overflow tests pass at 1.3x text.

### 3. Move to theme colors, still dark only (done)

- Add the extension with dark values only. Rename by script: commons, then customer app, partner app, console.
- Remove `const` where a color is no longer constant (about 150 places).
- Special cases: default parameters (`MLoading`, `ProfilRow`, `step_order_processing`), the skeleton
  painter, the `toMuted` / `toAccent` / `toDanger` helpers, and the one `RichText` (home greeting).
- Give the tests the new theme: both `golden_harness.dart` files, `true_rows_test`, `partner_app_test`,
  `sign_in_screen_test` and `partner_location_picker_test` name `appThemeData` directly.

Done when: **all golden images are identical to phase 2.** That proves nothing moved.

### 4. Light palette (done)

- Add the light values and the four new tokens.
- Fix what a palette alone does not fix:
  - Page background used as text on amber: `button_widget`, `image_picker_widget`,
    `dialog_simple_confirmation_widget`, `ordering_flow_screen`. Use `onBrand`.
  - Order slip and seal in `step_order_processing`. Use `paper` / `onPaper`.
  - Shop initials on dark cloth colors in `merchant_list_cards`. Keep the initial light in both modes.
  - Amber text, icons and controls. Use `brandInk`.
  - Input borders in light. Use `borderStrong`.
  - Shadows and glows with fixed colors in `m_card`, `m_button`, `m_swipe_to_confirm`,
    `m_floating_cart_bar`, `m_qty_stepper`.
  - The fade over the map in `location_picker_screen`, which fades through black.
  - Pin the camera screen to dark.
- Run every app golden test in light as well as dark.
- Add one test that checks the contrast of every text token on every ground and on its
  own tint, in both modes. List today's weak dark pairs as known exceptions.

Done when: the light images are reviewed, and the dark ones changed only where listed above.

### 5. The setting (done, device checks open)

- Add a `themeMode` provider in commons, saved in **its own** Hive box. Logging out clears the user box.
  Update the fake storage in both `fake_login.dart` files, which throws on methods it does not know.
- Set `theme`, `darkTheme` and `themeMode` in both apps.
- Set the status bar icons at the app root. Nothing sets them today, so light mode would show white
  icons on a light bar.
- Paint the status bar strip in `ScreenWrapper`, whose safe area sits outside the page background.
- Add the "Tampilan" row: customer app in Pengaturan; partner app in Settings above the mode switch,
  so shops and couriers both see it.
- Use the same splash background in both modes. The splash follows the phone, not the choice in the app.

Known limit: a guest cannot open Pengaturan, so a guest always follows the phone.

Done when: switching works with a sheet open, survives a restart and a logout, and is checked on an
Android phone (both apps) and an iPhone (customer app only), outdoors for the courier screens.

Checked so far: the customer app on an iPhone simulator (signed in, with a sheet open, after a
restart); both apps on an Android 15 emulator up to the first screen, in both modes, with the splash.
Still open: real phones, the partner app signed in, and outdoors.

### 6. Admin console (done)

- Light and dark versions of `buildAdminTheme`, with a choice above "Keluar" in the side rail.
- Check the Orders, Dashboard and courier verification pages first. Their status badges carry the
  most color.
- Set the page background in `web/index.html` so that loading does not flash.

### 7. Documents (done)

- Move `design/uploads/Mapalus_UI_UX_Architecture.md` to `docs/`, where `CLAUDE.md` already says it is,
  and correct it: it still names Inter.
- Record the font and theme decisions in ADR-0015.

## Risks

- **The rename touches nearly every screen.** Do not run other app work beside phase 3.
  The three unmerged remote branches (`refactor/design-system-and-monorepo`, `feature/announcement`,
  `staging`) are old, each 218 commits behind main, and are not a concern.
- **No light screen is released half-finished.** Until phase 5 the apps stay dark only.
- **Existing weak contrast in dark:** danger text on cards is 3.5:1 and muted text on raised cards is
  4.1:1. This plan leaves them alone.

## Not verified when this plan was agreed

The pull request of each phase says what was checked since.

- The fonts were measured in Chrome, not in Flutter.
- Screens were audited by reading code. No light screen has been run yet.
- Loading bundled fonts from the commons package should work with google_fonts 6.3.3, which matches
  by file name, but has not been tried.
