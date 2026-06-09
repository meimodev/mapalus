// Screen helpers — wrap content as a phone-shaped screen using DS tokens.

const Sk = window.MapalusTokens;

// Full-bleed phone screen container (no iOS chrome — clean preview)
function PhoneScreen({ children, statusBar = true, scroll = true, bg }) {
  return (
    <div style={{
      width: 360, height: 760,
      background: bg || Sk.color.canvas,
      color: Sk.color.inkHi,
      borderRadius: 36,
      border: `8px solid #0E0F12`,
      boxShadow: '0 30px 60px rgba(0,0,0,0.5), 0 0 0 1px rgba(255,255,255,0.05) inset',
      overflow: 'hidden',
      display: 'flex', flexDirection: 'column',
      position: 'relative',
      fontFamily: Sk.font.text,
    }}>
      {statusBar && <PhoneStatusBar/>}
      <div style={{
        flex: 1,
        overflowY: scroll ? 'auto' : 'hidden',
        overflowX: 'hidden',
      }}>
        {children}
      </div>
    </div>
  );
}

function PhoneStatusBar() {
  return (
    <div style={{
      height: 44, padding: '0 22px',
      display: 'flex', alignItems: 'center', justifyContent: 'space-between',
      flexShrink: 0,
      font: `600 14px/16px ${Sk.font.text}`,
      color: Sk.color.inkHi,
      background: 'transparent',
    }}>
      <span>9:41</span>
      <div style={{ display: 'flex', gap: 5, alignItems: 'center' }}>
        {/* signal */}
        <svg width="17" height="11" viewBox="0 0 17 11" fill="currentColor">
          <rect x="0" y="7" width="3" height="4" rx="0.5"/>
          <rect x="4.5" y="5" width="3" height="6" rx="0.5"/>
          <rect x="9" y="2.5" width="3" height="8.5" rx="0.5"/>
          <rect x="13.5" y="0" width="3" height="11" rx="0.5"/>
        </svg>
        {/* wifi */}
        <svg width="15" height="11" viewBox="0 0 15 11" fill="none" stroke="currentColor" strokeWidth="1.5">
          <path d="M1 4 A 7 7 0 0 1 14 4"/>
          <path d="M3.5 6.5 A 4 4 0 0 1 11.5 6.5"/>
          <circle cx="7.5" cy="9" r="1" fill="currentColor"/>
        </svg>
        {/* battery */}
        <svg width="25" height="11" viewBox="0 0 25 11" fill="none">
          <rect x="0.5" y="0.5" width="21" height="10" rx="2.5" stroke="currentColor" opacity="0.5"/>
          <rect x="2" y="2" width="18" height="7" rx="1.2" fill="currentColor"/>
          <rect x="22.5" y="3.5" width="1.5" height="4" rx="0.5" fill="currentColor" opacity="0.5"/>
        </svg>
      </div>
    </div>
  );
}

// Home indicator at bottom
function HomeIndicator({ light = false }) {
  return (
    <div style={{
      height: 28, display: 'flex', alignItems: 'center', justifyContent: 'center',
      flexShrink: 0,
    }}>
      <div style={{
        width: 110, height: 4, borderRadius: 2,
        background: light ? 'rgba(255,255,255,0.4)' : Sk.color.inkHi,
      }}/>
    </div>
  );
}

// Section title row inside a screen
function ScreenSectionTitle({ children, action }) {
  return (
    <div style={{
      display: 'flex', alignItems: 'center', justifyContent: 'space-between',
      padding: '20px 16px 8px',
    }}>
      <div style={{ font: `700 17px/22px ${Sk.font.text}`, color: Sk.color.inkHi, letterSpacing: -0.2 }}>{children}</div>
      {action && <button style={{
        background: 'transparent', border: 'none', cursor: 'pointer',
        color: Sk.color.brand,
        font: `600 13px/16px ${Sk.font.text}`,
      }}>{action}</button>}
    </div>
  );
}

// Stripe placeholder (image)
function ImgStripe({ h = 140, label, style = {} }) {
  return (
    <div style={{
      height: h,
      background: `repeating-linear-gradient(135deg, ${Sk.color.surfaceAlt} 0 8px, ${Sk.color.surfaceHi} 8px 16px)`,
      display: 'flex', alignItems: 'center', justifyContent: 'center',
      ...style,
    }}>
      {label && <div style={{
        font: `500 11px/14px ${Sk.font.mono}`,
        color: Sk.color.inkLo, padding: '4px 10px',
        background: 'rgba(0,0,0,0.4)', borderRadius: 6,
      }}>{label}</div>}
    </div>
  );
}

Object.assign(window, { PhoneScreen, PhoneStatusBar, HomeIndicator, ScreenSectionTitle, ImgStripe });
