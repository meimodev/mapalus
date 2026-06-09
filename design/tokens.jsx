// Mapalus Design System — Tokens
// Single source of truth. Loaded as a global before everything else.

const MapalusTokens = {
  // ──────────────────────────────────────────────
  // COLORS — Dark only. Warm charcoal base + amber accent.
  // ──────────────────────────────────────────────
  color: {
    // Canvas (most-recessed → most-elevated)
    canvas:    '#1A1B1F',  // page background, behind cards
    surface:   '#2C2E33',  // primary surface (per user spec)
    surfaceAlt:'#34363C',  // raised card / hover
    surfaceHi: '#3D4046',  // tooltip, popover, sheet head

    // Lines & dividers
    border:    '#3A3D44',  // hairline divider
    borderStrong: '#4A4E57',
    overlay:   'rgba(0,0,0,0.55)',

    // Ink (text)
    inkHi:     '#F5F2EC',  // primary — slightly warm off-white
    ink:       '#D7D3CB',  // secondary
    inkLo:     '#9A968D',  // muted / placeholder
    inkDim:    '#6A675F',  // disabled

    // Brand — warm amber/saffron (user-specified #F59500)
    brand:     '#F59500',
    brandHi:   '#FFAD33',  // hover / active highlight
    brandLo:   '#C77700',  // pressed / deep
    brandSoft: 'rgba(245,149,0,0.14)', // tinted bg
    brandRing: 'rgba(245,149,0,0.32)', // focus ring

    onBrand:   '#1A1206',  // text on brand fills (deep, warm)

    // Semantic
    success:   '#46C28C',
    successSoft: 'rgba(70,194,140,0.14)',
    warning:   '#F0B429',
    warningSoft: 'rgba(240,180,41,0.14)',
    danger:    '#E5484D',
    dangerSoft:'rgba(229,72,77,0.14)',
    info:      '#7AA2F7',
    infoSoft:  'rgba(122,162,247,0.14)',
  },

  // ──────────────────────────────────────────────
  // TYPOGRAPHY
  // Display: Fraunces (editorial serif, opsz 48)
  // Text:    Plus Jakarta Sans (Indonesian-made, geometric humanist)
  // Mono:    JetBrains Mono (specs only, not in app)
  // ──────────────────────────────────────────────
  font: {
    display: '"Fraunces", "Times New Roman", serif',
    text:    '"Plus Jakarta Sans", -apple-system, BlinkMacSystemFont, sans-serif',
    mono:    '"JetBrains Mono", ui-monospace, Menlo, monospace',
  },
  type: {
    // name, size, line-height, weight, tracking, family-key
    displayLg: { size: 36, lh: 40, w: 300, tr: -1.2, family: 'display', label: 'Display L' },
    displayMd: { size: 28, lh: 32, w: 300, tr: -0.8, family: 'display', label: 'Display M' },
    h1:        { size: 24, lh: 30, w: 700, tr: -0.4, family: 'text',    label: 'Heading 1' },
    h2:        { size: 20, lh: 26, w: 600, tr: -0.2, family: 'text',    label: 'Heading 2' },
    h3:        { size: 17, lh: 22, w: 600, tr: -0.1, family: 'text',    label: 'Heading 3' },
    bodyLg:    { size: 16, lh: 24, w: 400, tr: 0,    family: 'text',    label: 'Body L' },
    body:      { size: 14, lh: 20, w: 400, tr: 0,    family: 'text',    label: 'Body' },
    bodyStrong:{ size: 14, lh: 20, w: 600, tr: 0,    family: 'text',    label: 'Body Strong' },
    caption:   { size: 12, lh: 16, w: 500, tr: 0.1,  family: 'text',    label: 'Caption' },
    overline:  { size: 11, lh: 14, w: 600, tr: 1.2,  family: 'text',    label: 'Overline', uppercase: true },
    button:    { size: 15, lh: 20, w: 600, tr: -0.1, family: 'text',    label: 'Button' },
  },

  // ──────────────────────────────────────────────
  // SPACING — strict 4pt grid (8pt rhythm)
  // ──────────────────────────────────────────────
  space: {
    '0':  0,
    '1':  4,
    '2':  8,
    '3':  12,
    '4':  16,
    '5':  20,
    '6':  24,
    '8':  32,
    '10': 40,
    '12': 48,
    '16': 64,
  },

  // Corner radii
  radius: {
    none: 0,
    sm:   8,
    md:   12,
    lg:   16,
    xl:   20,
    '2xl':28,
    pill: 999,
  },

  // Elevation — dark mode uses subtle borders + soft black shadows
  elevation: {
    none: 'none',
    sm:   '0 1px 0 rgba(255,255,255,0.04) inset, 0 2px 6px rgba(0,0,0,0.30)',
    md:   '0 1px 0 rgba(255,255,255,0.05) inset, 0 6px 18px rgba(0,0,0,0.40)',
    lg:   '0 1px 0 rgba(255,255,255,0.06) inset, 0 14px 36px rgba(0,0,0,0.50)',
    glow: '0 0 0 4px rgba(245,149,0,0.18)',
  },

  // Motion
  motion: {
    fast:  '120ms cubic-bezier(0.2, 0.8, 0.2, 1)',
    base:  '200ms cubic-bezier(0.2, 0.8, 0.2, 1)',
    slow:  '320ms cubic-bezier(0.2, 0.8, 0.2, 1)',
  },
};

window.MapalusTokens = MapalusTokens;
