# All-sans fonts, and a light and a dark mode

The apps had a serif (Fraunces) for titles beside a sans (Plus Jakarta Sans), and only a dark look. Now there are two
sans faces and two modes, in all three apps. The steps are in `docs/DESIGN_REFRESH_PLAN.md`; how to use the result is in
`docs/Mapalus_UI_UX_Architecture.md`. This replaces the names in Decision 3 of ADR-0007, not the decision itself.

## Decision

- **Gabarito for display text, Figtree for everything else.** Four files, bundled once in `mapalus_flutter_commons`, and
  nothing is downloaded at runtime. No weight above SemiBold.
- **Colors come from the theme**, `context.colors.x` and `context.text.x`, held by a `ThemeExtension`. The fixed
  `BaseColor` and `BaseTypography` are gone, so a color that ignores the mode is hard to write.
- **Amber has two tokens.** `brand` is for shapes and is the same in both modes. `brandInk` is for small text and for an
  icon that is a button without a label. In light it is the dark ink, because the amber is only 2.3:1 on white.
- **The user chooses Ikuti sistem, Terang or Gelap.** It starts as Ikuti sistem. The choice belongs to the phone or
  browser, not the account: it has its own Hive box, so signing out keeps it.
- **Each image test compares both modes.**

## Rejected

- Swapping one global palette under the old names. It is a smaller change, but `const` widgets do not rebuild when it
  changes, so parts of an open screen would keep the old colors with no error.

- A darker amber (`#8F5200`) for every icon, border and text in light. It was the first version: it reads well, but it is
  brown, and next to an amber button it looked like another brand.

## Consequences

- Phones set to light changed to light with this update.
- A guest cannot open Pengaturan, so a guest follows the phone.
- Google Maps keeps its light look in both modes.
- The splash screen is the same in both modes, because it shows before the app can read the choice. For the same reason
  the console starts in the color of the browser.
