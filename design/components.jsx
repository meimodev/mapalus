// Mapalus DS — Component library
// All components used by the spec page AND meant to be lifted into the actual app.

const Mt = window.MapalusTokens;

// ───────────── BUTTONS ─────────────
function MButton({
  variant = 'primary', size = 'md', children, leading, trailing,
  full = false, disabled = false, loading = false, onClick,
}) {
  const sizes = {
    sm: { h: 36, px: 14, font: '13px/16px', radius: Mt.radius.md, gap: 6 },
    md: { h: 48, px: 18, font: '15px/20px', radius: Mt.radius.lg, gap: 8 },
    lg: { h: 56, px: 22, font: '16px/22px', radius: Mt.radius.lg, gap: 10 },
  }[size];
  const variants = {
    primary: {
      bg: Mt.color.brand, fg: Mt.color.onBrand,
      hover: Mt.color.brandHi, border: 'transparent',
      shadow: '0 6px 18px rgba(245,149,0,0.20)',
    },
    secondary: {
      bg: Mt.color.surfaceAlt, fg: Mt.color.inkHi,
      hover: Mt.color.surfaceHi, border: Mt.color.borderStrong,
      shadow: 'none',
    },
    tertiary: {
      bg: 'transparent', fg: Mt.color.inkHi,
      hover: Mt.color.surfaceAlt, border: 'transparent', shadow: 'none',
    },
    destructive: {
      bg: Mt.color.danger, fg: '#fff',
      hover: '#F25E62', border: 'transparent',
      shadow: '0 6px 18px rgba(229,72,77,0.22)',
    },
  }[variant];
  const [hover, setHover] = React.useState(false);
  return (
    <button
      onClick={onClick}
      disabled={disabled || loading}
      onMouseEnter={() => setHover(true)} onMouseLeave={() => setHover(false)}
      style={{
        display: 'inline-flex', alignItems: 'center', justifyContent: 'center',
        gap: sizes.gap,
        height: sizes.h, padding: `0 ${sizes.px}px`,
        width: full ? '100%' : 'auto',
        background: disabled ? Mt.color.surfaceAlt : (hover ? variants.hover : variants.bg),
        color: disabled ? Mt.color.inkDim : variants.fg,
        border: `1px solid ${variants.border}`,
        borderRadius: sizes.radius,
        boxShadow: disabled ? 'none' : variants.shadow,
        font: `600 ${sizes.font} ${Mt.font.text}`,
        letterSpacing: -0.1,
        cursor: disabled ? 'not-allowed' : 'pointer',
        transition: `background ${Mt.motion.fast}, box-shadow ${Mt.motion.fast}, transform ${Mt.motion.fast}`,
        transform: hover && !disabled ? 'translateY(-1px)' : 'translateY(0)',
        opacity: disabled ? 0.7 : 1,
      }}>
      {loading ? <Spinner color={variants.fg} /> : leading}
      {children}
      {trailing}
    </button>
  );
}

function Spinner({ color = '#fff', size = 16 }) {
  return (
    <span style={{
      width: size, height: size,
      border: `2px solid ${color}`,
      borderTopColor: 'transparent',
      borderRadius: '50%',
      display: 'inline-block',
      animation: 'm-spin 0.8s linear infinite',
    }}/>
  );
}

// ───────────── TEXT FIELD ─────────────
function MField({ label, hint, error, leading, trailing, placeholder, value, onChange, type = 'text', disabled, multiline = false, rows = 3 }) {
  const [focus, setFocus] = React.useState(false);
  const id = React.useId();
  const borderColor = error ? Mt.color.danger : (focus ? Mt.color.brand : Mt.color.border);
  const inputStyle = {
    flex: 1, height: multiline ? 'auto' : '100%',
    background: 'transparent', border: 'none', outline: 'none',
    font: `400 15px/22px ${Mt.font.text}`,
    color: Mt.color.inkHi,
    resize: 'none',
    fontFamily: 'inherit',
    padding: multiline ? '12px 0' : 0,
  };
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
      {label && <label htmlFor={id} style={{
        font: `600 13px/16px ${Mt.font.text}`, color: Mt.color.ink,
      }}>{label}</label>}
      <div style={{
        display: 'flex', alignItems: multiline ? 'flex-start' : 'center', gap: 10,
        height: multiline ? 'auto' : 48,
        minHeight: multiline ? 96 : undefined,
        padding: multiline ? '0 14px' : '0 14px',
        background: disabled ? Mt.color.surface : Mt.color.canvas,
        border: `1.5px solid ${borderColor}`,
        borderRadius: Mt.radius.md,
        boxShadow: focus ? `0 0 0 4px ${Mt.color.brandRing}` : 'none',
        transition: `border-color ${Mt.motion.fast}, box-shadow ${Mt.motion.fast}`,
      }}>
        {leading && <span style={{ color: Mt.color.inkLo, display: 'flex', paddingTop: multiline ? 14 : 0 }}>{leading}</span>}
        {multiline ? (
          <textarea
            id={id} disabled={disabled}
            defaultValue={value ?? undefined}
            onChange={onChange}
            placeholder={placeholder}
            rows={rows}
            onFocus={() => setFocus(true)} onBlur={() => setFocus(false)}
            style={inputStyle}/>
        ) : (
          <input
            id={id} type={type} disabled={disabled}
            {...(onChange ? { value: value ?? '', onChange } : { defaultValue: value ?? undefined })}
            placeholder={placeholder}
            onFocus={() => setFocus(true)} onBlur={() => setFocus(false)}
            style={inputStyle}/>
        )}
        {trailing && <span style={{ color: Mt.color.inkLo, display: 'flex', paddingTop: multiline ? 14 : 0 }}>{trailing}</span>}
      </div>
      {(hint || error) && <div style={{
        font: `500 12px/16px ${Mt.font.text}`,
        color: error ? Mt.color.danger : Mt.color.inkLo,
      }}>{error || hint}</div>}
    </div>
  );
}

// ───────────── SEARCH ─────────────
function MSearch({ placeholder = 'Cari di Mapalus', value, onChange }) {
  return (
    <div style={{
      display: 'flex', alignItems: 'center', gap: 10,
      height: 44, padding: '0 14px',
      background: Mt.color.surfaceAlt,
      borderRadius: Mt.radius.pill,
      border: `1px solid ${Mt.color.border}`,
    }}>
      <Icon name="search" size={18} color={Mt.color.inkLo}/>
      <input
        value={value ?? ''} onChange={onChange}
        placeholder={placeholder}
        style={{
          flex: 1, background: 'transparent', border: 'none', outline: 'none',
          font: `400 14px/20px ${Mt.font.text}`,
          color: Mt.color.inkHi,
        }}/>
      <Icon name="filter" size={18} color={Mt.color.inkLo}/>
    </div>
  );
}

// ───────────── CARDS ─────────────
function ServiceCard({ icon, label }) {
  const [hover, setHover] = React.useState(false);
  return (
    <button
      onMouseEnter={() => setHover(true)} onMouseLeave={() => setHover(false)}
      style={{
        display: 'flex', flexDirection: 'column', alignItems: 'flex-start',
        justifyContent: 'space-between',
        gap: 14,
        padding: 16,
        height: 110,
        background: hover ? Mt.color.surfaceHi : Mt.color.surfaceAlt,
        border: `1px solid ${Mt.color.border}`,
        borderRadius: Mt.radius.lg,
        cursor: 'pointer',
        transition: `background ${Mt.motion.fast}`,
        textAlign: 'left',
      }}>
      <div style={{
        width: 40, height: 40,
        background: Mt.color.brandSoft, borderRadius: Mt.radius.md,
        display: 'flex', alignItems: 'center', justifyContent: 'center',
      }}>
        <Icon name={icon} size={22} color={Mt.color.brand}/>
      </div>
      <div style={{
        font: `600 14px/18px ${Mt.font.text}`, color: Mt.color.inkHi,
      }}>{label}</div>
    </button>
  );
}

function MerchantCard({ name, kategori, rating, eta, distance }) {
  return (
    <div style={{
      background: Mt.color.surface,
      border: `1px solid ${Mt.color.border}`,
      borderRadius: Mt.radius.lg,
      overflow: 'hidden',
      cursor: 'pointer',
    }}>
      {/* Image placeholder */}
      <div style={{
        height: 120,
        background: `repeating-linear-gradient(135deg, ${Mt.color.surfaceAlt} 0 8px, ${Mt.color.surfaceHi} 8px 16px)`,
        position: 'relative',
      }}>
        <div style={{
          position: 'absolute', top: 12, left: 12,
          padding: '4px 10px',
          background: 'rgba(26,18,6,0.7)', backdropFilter: 'blur(8px)',
          color: Mt.color.inkHi,
          font: `600 11px/14px ${Mt.font.text}`,
          borderRadius: Mt.radius.pill,
        }}>{kategori}</div>
      </div>
      <div style={{ padding: 14 }}>
        <div style={{
          font: `600 15px/20px ${Mt.font.text}`, color: Mt.color.inkHi,
          marginBottom: 6,
        }}>{name}</div>
        <div style={{
          display: 'flex', alignItems: 'center', gap: 10,
          font: `500 12px/16px ${Mt.font.text}`, color: Mt.color.ink,
        }}>
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}>
            <Icon name="star" size={13} color={Mt.color.brand}/> {rating}
          </span>
          <span style={{ color: Mt.color.borderStrong }}>·</span>
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}>
            <Icon name="clock" size={13} color={Mt.color.inkLo}/> {eta}
          </span>
          <span style={{ color: Mt.color.borderStrong }}>·</span>
          <span style={{ color: Mt.color.inkLo }}>{distance}</span>
        </div>
      </div>
    </div>
  );
}

function ProductCard({ name, harga, qty = 0, onAdd, onSub }) {
  return (
    <div style={{
      background: Mt.color.surface,
      border: `1px solid ${Mt.color.border}`,
      borderRadius: Mt.radius.lg,
      overflow: 'hidden',
    }}>
      <div style={{
        height: 110,
        background: `repeating-linear-gradient(135deg, ${Mt.color.surfaceAlt} 0 8px, ${Mt.color.surfaceHi} 8px 16px)`,
      }}/>
      <div style={{ padding: 12 }}>
        <div style={{
          font: `500 13px/18px ${Mt.font.text}`, color: Mt.color.inkHi,
          minHeight: 36,
        }}>{name}</div>
        <div style={{
          display: 'flex', alignItems: 'center', justifyContent: 'space-between',
          marginTop: 8,
        }}>
          <div style={{
            font: `700 14px/18px ${Mt.font.text}`, color: Mt.color.inkHi,
          }}>Rp {harga.toLocaleString('id-ID')}</div>
          {qty === 0 ? (
            <button onClick={onAdd} style={{
              width: 32, height: 32, borderRadius: '50%',
              background: Mt.color.brand, color: Mt.color.onBrand,
              border: 'none', cursor: 'pointer',
              display: 'flex', alignItems: 'center', justifyContent: 'center',
              boxShadow: '0 2px 8px rgba(245,149,0,0.3)',
            }}><Icon name="plus" size={18}/></button>
          ) : (
            <div style={{
              display: 'flex', alignItems: 'center', gap: 6,
              background: Mt.color.brandSoft,
              borderRadius: Mt.radius.pill, padding: 2,
            }}>
              <button onClick={onSub} style={{
                width: 28, height: 28, borderRadius: '50%',
                background: 'transparent', color: Mt.color.brand,
                border: 'none', cursor: 'pointer',
                display: 'flex', alignItems: 'center', justifyContent: 'center',
              }}><Icon name="minus" size={14}/></button>
              <span style={{
                font: `700 13px/16px ${Mt.font.text}`, color: Mt.color.brand,
                minWidth: 16, textAlign: 'center',
              }}>{qty}</span>
              <button onClick={onAdd} style={{
                width: 28, height: 28, borderRadius: '50%',
                background: Mt.color.brand, color: Mt.color.onBrand,
                border: 'none', cursor: 'pointer',
                display: 'flex', alignItems: 'center', justifyContent: 'center',
              }}><Icon name="plus" size={14}/></button>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}

function OrderCard({ status, merchant, items, total, time }) {
  const tones = {
    'Sedang diproses': { fg: Mt.color.warning, bg: Mt.color.warningSoft },
    'Dalam perjalanan': { fg: Mt.color.info, bg: Mt.color.infoSoft },
    'Selesai': { fg: Mt.color.success, bg: Mt.color.successSoft },
    'Dibatalkan': { fg: Mt.color.danger, bg: Mt.color.dangerSoft },
  };
  const t = tones[status] || tones['Selesai'];
  return (
    <div style={{
      background: Mt.color.surface,
      border: `1px solid ${Mt.color.border}`,
      borderRadius: Mt.radius.lg,
      padding: 16,
    }}>
      <div style={{
        display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start',
        marginBottom: 12,
      }}>
        <div>
          <div style={{
            display: 'inline-block', padding: '4px 10px',
            background: t.bg, color: t.fg,
            font: `600 11px/14px ${Mt.font.text}`,
            borderRadius: Mt.radius.pill, marginBottom: 8,
          }}>{status}</div>
          <div style={{
            font: `600 15px/20px ${Mt.font.text}`, color: Mt.color.inkHi,
          }}>{merchant}</div>
          <div style={{
            font: `400 12px/16px ${Mt.font.text}`, color: Mt.color.inkLo,
            marginTop: 2,
          }}>{items} · {time}</div>
        </div>
        <div style={{
          font: `700 15px/20px ${Mt.font.text}`, color: Mt.color.inkHi,
        }}>Rp {total.toLocaleString('id-ID')}</div>
      </div>
      <div style={{ height: 1, background: Mt.color.border, margin: '0 -16px 12px' }}/>
      <button style={{
        width: '100%', height: 36,
        background: 'transparent', color: Mt.color.brand,
        border: `1px solid ${Mt.color.brand}`,
        borderRadius: Mt.radius.md,
        font: `600 13px/16px ${Mt.font.text}`,
        cursor: 'pointer',
      }}>Pesan lagi</button>
    </div>
  );
}

// ───────────── BADGES & CHIPS ─────────────
function MBadge({ children, tone = 'neutral' }) {
  const tones = {
    neutral: { bg: Mt.color.surfaceAlt, fg: Mt.color.ink },
    brand:   { bg: Mt.color.brandSoft, fg: Mt.color.brandHi },
    success: { bg: Mt.color.successSoft, fg: Mt.color.success },
    warning: { bg: Mt.color.warningSoft, fg: Mt.color.warning },
    danger:  { bg: Mt.color.dangerSoft, fg: Mt.color.danger },
    info:    { bg: Mt.color.infoSoft, fg: Mt.color.info },
  };
  const t = tones[tone];
  return (
    <span style={{
      display: 'inline-flex', alignItems: 'center', gap: 4,
      padding: '4px 10px',
      background: t.bg, color: t.fg,
      borderRadius: Mt.radius.pill,
      font: `600 11px/14px ${Mt.font.text}`,
    }}>{children}</span>
  );
}

function MChip({ children, active = false, onClick }) {
  return (
    <button onClick={onClick} style={{
      display: 'inline-flex', alignItems: 'center', gap: 6,
      padding: '8px 14px',
      background: active ? Mt.color.brand : Mt.color.surfaceAlt,
      color: active ? Mt.color.onBrand : Mt.color.ink,
      border: `1px solid ${active ? 'transparent' : Mt.color.border}`,
      borderRadius: Mt.radius.pill,
      font: `600 13px/16px ${Mt.font.text}`,
      cursor: 'pointer',
      transition: `all ${Mt.motion.fast}`,
    }}>{children}</button>
  );
}

// ───────────── BOTTOM TAB BAR ─────────────
function MTabBar({ active = 'home', onChange }) {
  const tabs = [
    { id: 'home', label: 'Beranda', icon: 'home' },
    { id: 'search', label: 'Cari', icon: 'search' },
    { id: 'orders', label: 'Pesanan', icon: 'inbox' },
    { id: 'profile', label: 'Profil', icon: 'user' },
  ];
  return (
    <div style={{
      display: 'flex', justifyContent: 'space-around',
      padding: '8px 8px 24px',
      background: Mt.color.surface,
      borderTop: `1px solid ${Mt.color.border}`,
    }}>
      {tabs.map(tab => {
        const isActive = active === tab.id;
        return (
          <button key={tab.id} onClick={() => onChange?.(tab.id)} style={{
            display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 4,
            padding: '8px 12px',
            background: 'transparent', border: 'none', cursor: 'pointer',
            color: isActive ? Mt.color.brand : Mt.color.inkLo,
            transition: `color ${Mt.motion.fast}`,
          }}>
            <Icon name={tab.icon} size={22} strokeWidth={isActive ? 2 : 1.6}/>
            <span style={{
              font: `${isActive ? 600 : 500} 11px/14px ${Mt.font.text}`,
            }}>{tab.label}</span>
          </button>
        );
      })}
    </div>
  );
}

// ───────────── TOP APP BAR ─────────────
function MAppBar({ title, leading = 'back', trailing, large = false }) {
  return (
    <div style={{
      display: 'flex', alignItems: 'center',
      padding: large ? '8px 16px 16px' : '8px 8px',
      gap: 8,
    }}>
      {leading === 'back' && (
        <button style={{
          width: 40, height: 40, borderRadius: '50%',
          background: Mt.color.surfaceAlt, border: `1px solid ${Mt.color.border}`,
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          cursor: 'pointer', color: Mt.color.inkHi,
        }}><Icon name="chevronLeft" size={18}/></button>
      )}
      {leading === 'menu' && (
        <button style={{
          width: 40, height: 40,
          background: 'transparent', border: 'none',
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          cursor: 'pointer', color: Mt.color.inkHi,
        }}><Icon name="filter" size={20}/></button>
      )}
      <div style={{ flex: 1, paddingLeft: leading === 'none' ? 8 : 0 }}>
        <div style={{
          font: large
            ? `300 28px/32px ${Mt.font.display}`
            : `600 17px/22px ${Mt.font.text}`,
          letterSpacing: large ? -0.6 : -0.1,
          color: Mt.color.inkHi,
        }}>{title}</div>
      </div>
      {trailing}
    </div>
  );
}

// ───────────── STATUS TIMELINE ─────────────
function MTimeline({ steps, current = 1 }) {
  return (
    <div style={{ display: 'flex', flexDirection: 'column' }}>
      {steps.map((step, i) => {
        const done = i < current;
        const active = i === current;
        const upcoming = i > current;
        return (
          <div key={i} style={{ display: 'flex', gap: 14, position: 'relative' }}>
            <div style={{
              display: 'flex', flexDirection: 'column', alignItems: 'center',
              paddingTop: 2,
            }}>
              <div style={{
                width: 24, height: 24, borderRadius: '50%',
                background: done ? Mt.color.brand : (active ? Mt.color.brandSoft : Mt.color.surfaceAlt),
                border: `2px solid ${active ? Mt.color.brand : (done ? Mt.color.brand : Mt.color.border)}`,
                display: 'flex', alignItems: 'center', justifyContent: 'center',
                color: done ? Mt.color.onBrand : Mt.color.brand,
                boxShadow: active ? `0 0 0 6px ${Mt.color.brandRing}` : 'none',
                transition: `all ${Mt.motion.base}`,
              }}>
                {done && <Icon name="check" size={12} strokeWidth={3}/>}
                {active && <div style={{ width: 8, height: 8, background: Mt.color.brand, borderRadius: '50%' }}/>}
              </div>
              {i < steps.length - 1 && (
                <div style={{
                  width: 2, flex: 1, minHeight: 32,
                  background: done ? Mt.color.brand : Mt.color.border,
                  marginTop: 2,
                }}/>
              )}
            </div>
            <div style={{ paddingBottom: 24, flex: 1 }}>
              <div style={{
                font: `600 14px/18px ${Mt.font.text}`,
                color: upcoming ? Mt.color.inkLo : Mt.color.inkHi,
              }}>{step.title}</div>
              {step.detail && <div style={{
                font: `400 12px/16px ${Mt.font.text}`,
                color: Mt.color.inkLo, marginTop: 2,
              }}>{step.detail}</div>}
            </div>
          </div>
        );
      })}
    </div>
  );
}

// ───────────── BOTTOM SHEET ─────────────
function MBottomSheet({ title, children, onClose }) {
  return (
    <div style={{
      background: Mt.color.surface,
      borderTopLeftRadius: 24, borderTopRightRadius: 24,
      padding: '8px 0 24px',
      boxShadow: Mt.elevation.lg,
    }}>
      <div style={{
        width: 36, height: 4, background: Mt.color.borderStrong,
        borderRadius: 2, margin: '6px auto 14px',
      }}/>
      {title && (
        <div style={{
          display: 'flex', alignItems: 'center', justifyContent: 'space-between',
          padding: '0 20px 16px',
          borderBottom: `1px solid ${Mt.color.border}`,
        }}>
          <div style={{
            font: `600 17px/22px ${Mt.font.text}`, color: Mt.color.inkHi,
          }}>{title}</div>
          {onClose && (
            <button onClick={onClose} style={{
              width: 32, height: 32, borderRadius: '50%',
              background: Mt.color.surfaceAlt, border: 'none',
              display: 'flex', alignItems: 'center', justifyContent: 'center',
              color: Mt.color.ink, cursor: 'pointer',
            }}><Icon name="x" size={16}/></button>
          )}
        </div>
      )}
      <div style={{ padding: '16px 20px 0' }}>{children}</div>
    </div>
  );
}

// ───────────── SKELETON ─────────────
function MSkeleton({ w = '100%', h = 16, radius = 8, style = {} }) {
  return (
    <div style={{
      width: w, height: h, borderRadius: radius,
      background: `linear-gradient(90deg, ${Mt.color.surfaceAlt} 0%, ${Mt.color.surfaceHi} 50%, ${Mt.color.surfaceAlt} 100%)`,
      backgroundSize: '200% 100%',
      animation: 'm-shimmer 1.4s ease-in-out infinite',
      ...style,
    }}/>
  );
}

// ───────────── SWIPE TO CONFIRM ─────────────
function MSwipeConfirm({ label = 'Geser untuk konfirmasi', onConfirm }) {
  const [x, setX] = React.useState(0);
  const [confirmed, setConfirmed] = React.useState(false);
  const trackRef = React.useRef(null);
  const dragRef = React.useRef({ active: false, startX: 0 });
  const TRACK_W = 320;
  const KNOB_W = 56;
  const MAX_X = TRACK_W - KNOB_W - 8;

  const onDown = (e) => {
    dragRef.current = { active: true, startX: (e.touches?.[0]?.clientX ?? e.clientX) - x };
  };
  const onMove = (e) => {
    if (!dragRef.current.active) return;
    const cx = e.touches?.[0]?.clientX ?? e.clientX;
    const next = Math.max(0, Math.min(MAX_X, cx - dragRef.current.startX));
    setX(next);
  };
  const onUp = () => {
    if (!dragRef.current.active) return;
    dragRef.current.active = false;
    if (x > MAX_X * 0.85) {
      setX(MAX_X); setConfirmed(true); onConfirm?.();
    } else {
      setX(0);
    }
  };
  React.useEffect(() => {
    window.addEventListener('mousemove', onMove);
    window.addEventListener('mouseup', onUp);
    window.addEventListener('touchmove', onMove);
    window.addEventListener('touchend', onUp);
    return () => {
      window.removeEventListener('mousemove', onMove);
      window.removeEventListener('mouseup', onUp);
      window.removeEventListener('touchmove', onMove);
      window.removeEventListener('touchend', onUp);
    };
  });

  const progress = x / MAX_X;
  return (
    <div ref={trackRef} style={{
      width: TRACK_W, height: 64, padding: 4,
      background: Mt.color.surfaceAlt,
      border: `1px solid ${Mt.color.border}`,
      borderRadius: Mt.radius.pill,
      position: 'relative',
      userSelect: 'none',
    }}>
      <div style={{
        position: 'absolute', inset: 4,
        background: `linear-gradient(90deg, ${Mt.color.brand} 0%, ${Mt.color.brand} ${progress*100}%, transparent ${progress*100}%)`,
        borderRadius: Mt.radius.pill,
        opacity: 0.3,
        transition: dragRef.current.active ? 'none' : `all ${Mt.motion.base}`,
      }}/>
      <div style={{
        position: 'absolute', inset: 0,
        display: 'flex', alignItems: 'center', justifyContent: 'center',
        font: `600 14px/18px ${Mt.font.text}`,
        color: confirmed ? Mt.color.onBrand : Mt.color.ink,
        opacity: confirmed ? 1 : Math.max(0.4, 1 - progress * 1.2),
        pointerEvents: 'none',
        letterSpacing: 0.2,
      }}>{confirmed ? '✓ Terkonfirmasi' : label}</div>
      <div
        onMouseDown={onDown} onTouchStart={onDown}
        style={{
          position: 'absolute', top: 4, left: 4,
          width: KNOB_W, height: 56, borderRadius: '50%',
          background: Mt.color.brand,
          color: Mt.color.onBrand,
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          transform: `translateX(${x}px)`,
          transition: dragRef.current.active ? 'none' : `transform ${Mt.motion.base}`,
          cursor: 'grab',
          boxShadow: '0 4px 12px rgba(245,149,0,0.4)',
        }}>
        <Icon name="arrowRight" size={22} strokeWidth={2}/>
      </div>
    </div>
  );
}

// ───────────── FLOATING CART BAR ─────────────
function MCartBar({ count = 3, total = 84000, onCheckout }) {
  return (
    <div style={{
      display: 'flex', alignItems: 'center', justifyContent: 'space-between',
      padding: 12,
      background: Mt.color.brand, color: Mt.color.onBrand,
      borderRadius: Mt.radius.lg,
      boxShadow: '0 12px 32px rgba(245,149,0,0.35)',
    }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
        <div style={{
          width: 36, height: 36, borderRadius: 10,
          background: 'rgba(26,18,6,0.18)',
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          font: `700 14px/18px ${Mt.font.text}`,
        }}>{count}</div>
        <div>
          <div style={{ font: `500 11px/14px ${Mt.font.text}`, opacity: 0.7 }}>
            {count} item · Total
          </div>
          <div style={{ font: `700 16px/20px ${Mt.font.text}` }}>
            Rp {total.toLocaleString('id-ID')}
          </div>
        </div>
      </div>
      <button onClick={onCheckout} style={{
        display: 'flex', alignItems: 'center', gap: 6,
        padding: '10px 16px',
        background: Mt.color.onBrand, color: Mt.color.brand,
        border: 'none', borderRadius: Mt.radius.md,
        font: `700 14px/18px ${Mt.font.text}`,
        cursor: 'pointer',
      }}>Checkout <Icon name="arrowRight" size={16} strokeWidth={2.4}/></button>
    </div>
  );
}

// ───────────── TOAST ─────────────
function MToast({ tone = 'info', title, message }) {
  const tones = {
    info:    { bg: Mt.color.info,    bgSoft: 'rgba(122,162,247,0.15)', icon: 'info' },
    success: { bg: Mt.color.success, bgSoft: 'rgba(70,194,140,0.15)',  icon: 'check' },
    warning: { bg: Mt.color.warning, bgSoft: 'rgba(240,180,41,0.15)',  icon: 'alert' },
    danger:  { bg: Mt.color.danger,  bgSoft: 'rgba(229,72,77,0.15)',   icon: 'alert' },
  };
  const t = tones[tone];
  return (
    <div style={{
      display: 'flex', alignItems: 'flex-start', gap: 12,
      padding: 14,
      background: Mt.color.surfaceHi,
      border: `1px solid ${Mt.color.border}`,
      borderLeft: `3px solid ${t.bg}`,
      borderRadius: Mt.radius.md,
      boxShadow: Mt.elevation.md,
      minWidth: 280, maxWidth: 360,
    }}>
      <div style={{
        width: 28, height: 28, borderRadius: '50%',
        background: t.bgSoft,
        display: 'flex', alignItems: 'center', justifyContent: 'center',
        color: t.bg, flexShrink: 0,
      }}><Icon name={t.icon} size={16} strokeWidth={2}/></div>
      <div style={{ flex: 1 }}>
        {title && <div style={{
          font: `600 13px/18px ${Mt.font.text}`, color: Mt.color.inkHi,
        }}>{title}</div>}
        <div style={{
          font: `400 12px/16px ${Mt.font.text}`,
          color: Mt.color.ink, marginTop: 2,
        }}>{message}</div>
      </div>
    </div>
  );
}

// ───────────── EMPTY STATE ─────────────
function MEmpty({ title, message, action }) {
  return (
    <div style={{
      display: 'flex', flexDirection: 'column', alignItems: 'center',
      textAlign: 'center', padding: '32px 20px',
    }}>
      {/* Stylized illustration — abstract geometric */}
      <svg width="120" height="120" viewBox="0 0 120 120" fill="none" style={{ marginBottom: 20 }}>
        <circle cx="60" cy="60" r="48" fill={Mt.color.surfaceAlt} stroke={Mt.color.border}/>
        <rect x="36" y="44" width="48" height="36" rx="8"
              fill={Mt.color.surface} stroke={Mt.color.borderStrong} strokeWidth="1.5"/>
        <path d="M36 56h48" stroke={Mt.color.borderStrong} strokeWidth="1.5"/>
        <circle cx="44" cy="50" r="2" fill={Mt.color.brand}/>
        <circle cx="50" cy="50" r="2" fill={Mt.color.borderStrong}/>
        <path d="M44 66h32M44 72h20" stroke={Mt.color.borderStrong} strokeWidth="1.5" strokeLinecap="round"/>
      </svg>
      <div style={{
        font: `300 22px/28px ${Mt.font.display}`, color: Mt.color.inkHi,
        letterSpacing: -0.4,
      }}>{title}</div>
      <div style={{
        font: `400 14px/20px ${Mt.font.text}`, color: Mt.color.inkLo,
        marginTop: 6, marginBottom: 20, maxWidth: 280, textWrap: 'pretty',
      }}>{message}</div>
      {action && <MButton variant="primary" size="md">{action}</MButton>}
    </div>
  );
}

Object.assign(window, {
  MButton, Spinner, MField, MSearch,
  ServiceCard, MerchantCard, ProductCard, OrderCard,
  MBadge, MChip, MTabBar, MAppBar, MTimeline, MBottomSheet,
  MSkeleton, MSwipeConfirm, MCartBar, MToast, MEmpty,
});
