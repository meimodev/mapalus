// Mapalus DS — Spec-page primitives
// Helpers for displaying tokens & components in the docs.

const T = window.MapalusTokens;

// Section header — anchor target for sticky nav
function DSSection({ id, kicker, title, lede, children }) {
  return (
    <section id={id} style={{ scrollMarginTop: 24, marginBottom: 80 }}>
      <div style={{ marginBottom: 32, maxWidth: 720 }}>
        {kicker && (
          <div style={{
            font: `${T.type.overline.w} ${T.type.overline.size}px/${T.type.overline.lh}px ${T.font.text}`,
            letterSpacing: T.type.overline.tr, textTransform: 'uppercase',
            color: T.color.brand, marginBottom: 10,
          }}>{kicker}</div>
        )}
        <h2 style={{
          margin: 0,
          font: `300 ${T.type.displayMd.size}px/${T.type.displayMd.lh}px ${T.font.display}`,
          letterSpacing: T.type.displayMd.tr, color: T.color.inkHi,
        }}>{title}</h2>
        {lede && <p style={{
          margin: '14px 0 0',
          font: `400 ${T.type.bodyLg.size}px/${T.type.bodyLg.lh + 4}px ${T.font.text}`,
          color: T.color.ink, textWrap: 'pretty',
        }}>{lede}</p>}
      </div>
      {children}
    </section>
  );
}

// Sub-section block (smaller header inside a section)
function DSBlock({ title, hint, children, style = {} }) {
  return (
    <div style={{ marginBottom: 40, ...style }}>
      {title && (
        <div style={{ display: 'flex', alignItems: 'baseline', gap: 12, marginBottom: 16 }}>
          <h3 style={{
            margin: 0,
            font: `${T.type.h3.w} ${T.type.h3.size}px/${T.type.h3.lh}px ${T.font.text}`,
            letterSpacing: T.type.h3.tr, color: T.color.inkHi,
          }}>{title}</h3>
          {hint && <span style={{
            font: `${T.type.caption.w} ${T.type.caption.size}px/${T.type.caption.lh}px ${T.font.text}`,
            color: T.color.inkLo,
          }}>{hint}</span>}
        </div>
      )}
      {children}
    </div>
  );
}

// Card holding a demo + spec
function DSPanel({ children, padded = true, style = {} }) {
  return (
    <div style={{
      background: T.color.surface,
      border: `1px solid ${T.color.border}`,
      borderRadius: T.radius.lg,
      padding: padded ? 24 : 0,
      ...style,
    }}>{children}</div>
  );
}

// Demo stage with subtle dotted bg
function DSStage({ children, height, style = {} }) {
  return (
    <div style={{
      background: T.color.canvas,
      backgroundImage: `radial-gradient(${T.color.border} 1px, transparent 1px)`,
      backgroundSize: '16px 16px',
      border: `1px solid ${T.color.border}`,
      borderRadius: T.radius.lg,
      padding: 32,
      minHeight: height || 'auto',
      display: 'flex', alignItems: 'center', justifyContent: 'center',
      ...style,
    }}>{children}</div>
  );
}

// Color swatch
function Swatch({ name, value, tokenName, contrast }) {
  const isLight = (() => {
    const m = value.match(/#([0-9a-f]{6})/i);
    if (!m) return false;
    const n = parseInt(m[1], 16);
    const r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255;
    return (r * 0.299 + g * 0.587 + b * 0.114) > 160;
  })();
  return (
    <div style={{
      background: T.color.surface,
      border: `1px solid ${T.color.border}`,
      borderRadius: T.radius.md,
      overflow: 'hidden',
    }}>
      <div style={{
        height: 92, background: value,
        display: 'flex', alignItems: 'flex-end', padding: 12,
        borderBottom: `1px solid ${T.color.border}`,
      }}>
        {contrast && (
          <span style={{
            font: `500 11px/14px ${T.font.mono}`,
            color: isLight ? '#000' : '#fff',
            opacity: 0.7,
          }}>{contrast}</span>
        )}
      </div>
      <div style={{ padding: '12px 14px' }}>
        <div style={{
          font: `600 13px/16px ${T.font.text}`, color: T.color.inkHi,
        }}>{name}</div>
        <div style={{
          font: `400 11px/14px ${T.font.mono}`, color: T.color.inkLo,
          marginTop: 4,
        }}>{value.toUpperCase()}</div>
        {tokenName && <div style={{
          font: `400 10px/14px ${T.font.mono}`, color: T.color.brand, opacity: 0.85,
          marginTop: 2,
        }}>{tokenName}</div>}
      </div>
    </div>
  );
}

// Type-scale row
function TypeRow({ name, sample, spec }) {
  const s = spec;
  return (
    <div style={{
      display: 'grid', gridTemplateColumns: '160px 1fr 220px',
      alignItems: 'center', gap: 24, padding: '20px 0',
      borderTop: `1px solid ${T.color.border}`,
    }}>
      <div>
        <div style={{ font: `600 13px/16px ${T.font.text}`, color: T.color.inkHi }}>{s.label}</div>
        <div style={{ font: `400 11px/14px ${T.font.mono}`, color: T.color.brand, marginTop: 4 }}>type.{name}</div>
      </div>
      <div style={{
        font: `${s.w} ${s.size}px/${s.lh}px ${s.family === 'display' ? T.font.display : T.font.text}`,
        letterSpacing: s.tr,
        textTransform: s.uppercase ? 'uppercase' : 'none',
        color: T.color.inkHi,
      }}>{sample}</div>
      <div style={{ font: `400 11px/16px ${T.font.mono}`, color: T.color.inkLo }}>
        {s.size}/{s.lh} · {s.w} · {s.tr > 0 ? '+' : ''}{s.tr}
      </div>
    </div>
  );
}

// Spec list (key/value pairs)
function SpecList({ items }) {
  return (
    <div style={{
      background: T.color.canvas,
      border: `1px solid ${T.color.border}`,
      borderRadius: T.radius.md,
      padding: '4px 16px',
    }}>
      {items.map((it, i) => (
        <div key={i} style={{
          display: 'flex', justifyContent: 'space-between', alignItems: 'center',
          padding: '12px 0',
          borderTop: i === 0 ? 'none' : `1px solid ${T.color.border}`,
        }}>
          <span style={{ font: `400 13px/16px ${T.font.text}`, color: T.color.ink }}>{it.label}</span>
          <span style={{ font: `400 12px/16px ${T.font.mono}`, color: T.color.inkHi }}>{it.value}</span>
        </div>
      ))}
    </div>
  );
}

// Tag / pill (for usage labels in docs)
function DSTag({ children, tone = 'neutral' }) {
  const tones = {
    neutral: { bg: T.color.surfaceAlt, fg: T.color.ink, bd: T.color.border },
    brand:   { bg: T.color.brandSoft, fg: T.color.brandHi, bd: 'transparent' },
    ok:      { bg: T.color.successSoft, fg: T.color.success, bd: 'transparent' },
  };
  const t = tones[tone];
  return (
    <span style={{
      display: 'inline-flex', alignItems: 'center', gap: 6,
      padding: '4px 10px',
      background: t.bg, color: t.fg,
      border: `1px solid ${t.bd}`,
      borderRadius: T.radius.pill,
      font: `600 11px/14px ${T.font.text}`,
      letterSpacing: 0.2,
    }}>{children}</span>
  );
}

// Phone slot — places content inside an iOS frame at scaled size
function PhoneSlot({ children, label, height = 720, scale = 0.78 }) {
  return (
    <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 14 }}>
      <div style={{
        width: 402 * scale, height: height * scale,
        position: 'relative', overflow: 'hidden',
      }}>
        <div style={{
          position: 'absolute', top: 0, left: 0,
          transform: `scale(${scale})`, transformOrigin: 'top left',
        }}>
          <IOSDevice width={402} height={height} dark={true}>
            {children}
          </IOSDevice>
        </div>
      </div>
      {label && <div style={{
        font: `500 12px/16px ${T.font.text}`, color: T.color.inkLo,
      }}>{label}</div>}
    </div>
  );
}

// Generic icon (stroke) — for icons-reference and component glyphs
function Icon({ name, size = 20, color = 'currentColor', strokeWidth = 1.6 }) {
  const paths = {
    home: <><path d="M3 11l9-7 9 7v9a2 2 0 0 1-2 2h-4v-7h-6v7H5a2 2 0 0 1-2-2v-9z"/></>,
    search: <><circle cx="11" cy="11" r="7"/><path d="M21 21l-4.3-4.3"/></>,
    bag: <><path d="M5 8h14l-1.5 12a2 2 0 0 1-2 1.7H8.5a2 2 0 0 1-2-1.7L5 8z"/><path d="M9 8V6a3 3 0 0 1 6 0v2"/></>,
    user: <><circle cx="12" cy="8" r="4"/><path d="M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6"/></>,
    bell: <><path d="M6 16V11a6 6 0 0 1 12 0v5l1.5 2H4.5L6 16z"/><path d="M10 21a2 2 0 0 0 4 0"/></>,
    plus: <><path d="M12 5v14M5 12h14"/></>,
    minus: <><path d="M5 12h14"/></>,
    chevron: <><path d="M9 6l6 6-6 6"/></>,
    chevronDown: <><path d="M6 9l6 6 6-6"/></>,
    chevronLeft: <><path d="M15 6l-6 6 6 6"/></>,
    check: <><path d="M5 12l5 5L20 7"/></>,
    x: <><path d="M6 6l12 12M18 6L6 18"/></>,
    cutlery: <><path d="M7 3v18M4 3v6a3 3 0 0 0 6 0V3"/><path d="M17 14V3c-2 0-3 2-3 5s1 6 3 6zM17 14v7"/></>,
    basket: <><path d="M3 9h18l-2 11a2 2 0 0 1-2 1.7H7a2 2 0 0 1-2-1.7L3 9z"/><path d="M8 9l4-6 4 6"/><path d="M10 13v4M14 13v4"/></>,
    hanger: <><path d="M12 7a2 2 0 1 1 2 2"/><path d="M12 9v3"/><path d="M3 19l9-7 9 7v1H3v-1z"/></>,
    car: <><path d="M5 16l-1-5h16l-1 5"/><path d="M5 16h14v3a1 1 0 0 1-1 1h-1v-1H7v1H6a1 1 0 0 1-1-1v-3z"/><circle cx="8" cy="16" r="1.5"/><circle cx="16" cy="16" r="1.5"/></>,
    pin: <><path d="M12 21s7-7.5 7-12a7 7 0 0 0-14 0c0 4.5 7 12 7 12z"/><circle cx="12" cy="9" r="2.5"/></>,
    clock: <><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></>,
    phone: <><path d="M5 4h3l2 5-2 1c1 2 3 4 5 5l1-2 5 2v3a2 2 0 0 1-2 2A14 14 0 0 1 3 6a2 2 0 0 1 2-2z"/></>,
    chat: <><path d="M4 5h16v11H8l-4 4V5z"/></>,
    star: <><path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9L12 3z"/></>,
    wallet: <><path d="M3 7a2 2 0 0 1 2-2h13l1 4H5a2 2 0 0 1-2-2z"/><path d="M3 7v11a2 2 0 0 0 2 2h15v-4h-4a2 2 0 0 1 0-4h4V7"/></>,
    settings: <><circle cx="12" cy="12" r="3"/><path d="M19 12a7 7 0 0 0-.1-1.3l2-1.5-2-3.4-2.3.9a7 7 0 0 0-2.2-1.3L14 3h-4l-.4 2.4a7 7 0 0 0-2.2 1.3l-2.3-.9-2 3.4 2 1.5A7 7 0 0 0 5 12c0 .4 0 .9.1 1.3l-2 1.5 2 3.4 2.3-.9a7 7 0 0 0 2.2 1.3L10 21h4l.4-2.4a7 7 0 0 0 2.2-1.3l2.3.9 2-3.4-2-1.5c.1-.4.1-.9.1-1.3z"/></>,
    info: <><circle cx="12" cy="12" r="9"/><path d="M12 8h.01M11 12h1v5h1"/></>,
    alert: <><path d="M12 3l10 18H2L12 3z"/><path d="M12 10v5M12 18h.01"/></>,
    box: <><path d="M3 8l9-5 9 5v8l-9 5-9-5V8z"/><path d="M3 8l9 5 9-5M12 13v9"/></>,
    inbox: <><path d="M3 13l3-8h12l3 8"/><path d="M3 13v6h18v-6h-6a3 3 0 0 1-6 0H3z"/></>,
    map: <><path d="M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2V6z"/><path d="M9 4v14M15 6v14"/></>,
    arrowRight: <><path d="M5 12h14M13 6l6 6-6 6"/></>,
    filter: <><path d="M4 5h16M7 12h10M10 19h4"/></>,
    qris: <><rect x="3" y="3" width="7" height="7"/><rect x="14" y="3" width="7" height="7"/><rect x="3" y="14" width="7" height="7"/><path d="M14 14h3v3h-3zM20 14v3M14 20h3M20 20h1"/></>,
    cash: <><rect x="2" y="6" width="20" height="12" rx="2"/><circle cx="12" cy="12" r="3"/><path d="M5 9v.01M19 15v.01"/></>,
    heart: <><path d="M12 21s-7-4.5-9.5-9A5 5 0 0 1 12 6a5 5 0 0 1 9.5 6c-2.5 4.5-9.5 9-9.5 9z"/></>,
    ticket: <><path d="M3 9a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2v2a2 2 0 0 0 0 4v2a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-2a2 2 0 0 0 0-4V9z"/><path d="M10 7v10" strokeDasharray="2 2"/></>,
    bolt: <><path d="M13 3L4 14h6l-1 7 9-11h-6l1-7z"/></>,
    camera: <><path d="M3 8a2 2 0 0 1 2-2h2l2-2h6l2 2h2a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8z"/><circle cx="12" cy="13" r="3.5"/></>,
  };
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none"
         stroke={color} strokeWidth={strokeWidth}
         strokeLinecap="round" strokeLinejoin="round">
      {paths[name] || null}
    </svg>
  );
}

Object.assign(window, {
  DSSection, DSBlock, DSPanel, DSStage, Swatch, TypeRow, SpecList, DSTag, PhoneSlot, Icon,
});
