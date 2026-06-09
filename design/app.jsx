// Mapalus DS — App shell (sticky nav + composes all sections + tweaks panel)

const Ak = window.MapalusTokens;

const TWEAK_DEFAULTS = /*EDITMODE-BEGIN*/{
  "fontPairing": "fraunces-jakarta",
  "accent": "amber",
  "density": "regular"
}/*EDITMODE-END*/;

const FONT_PAIRINGS = {
  'fraunces-jakarta': { display: '"Fraunces", serif', text: '"Plus Jakarta Sans", sans-serif', label: 'Fraunces + Plus Jakarta' },
  'dmserif-inter':    { display: '"DM Serif Display", serif', text: '"Inter", sans-serif', label: 'DM Serif + Inter' },
  'instrument-geist': { display: '"Instrument Serif", serif', text: '"Geist", sans-serif', label: 'Instrument + Geist' },
  'jakarta-only':     { display: '"Plus Jakarta Sans", sans-serif', text: '"Plus Jakarta Sans", sans-serif', label: 'Plus Jakarta (mono-font)' },
};

const ACCENT_OPTIONS = {
  amber:    { brand: '#F59500', hi: '#FFAD33', lo: '#C77700', soft: 'rgba(245,149,0,0.14)', ring: 'rgba(245,149,0,0.32)', onBrand: '#1A1206', label: 'Amber (default)' },
  coral:    { brand: '#FF6B5C', hi: '#FF8B7E', lo: '#D14B3D', soft: 'rgba(255,107,92,0.14)', ring: 'rgba(255,107,92,0.32)', onBrand: '#1F0A07', label: 'Coral' },
  emerald:  { brand: '#46C28C', hi: '#67D4A4', lo: '#2E9C6E', soft: 'rgba(70,194,140,0.14)', ring: 'rgba(70,194,140,0.32)', onBrand: '#06190E', label: 'Emerald' },
  saffron:  { brand: '#E8B14A', hi: '#F5C266', lo: '#B88A2E', soft: 'rgba(232,177,74,0.14)', ring: 'rgba(232,177,74,0.32)', onBrand: '#1F1505', label: 'Saffron' },
};

function NavItem({ href, label, active }) {
  return (
    <a href={href} style={{
      display: 'block', padding: '6px 12px',
      borderLeft: `2px solid ${active ? Ak.color.brand : 'transparent'}`,
      color: active ? Ak.color.inkHi : Ak.color.ink,
      font: `${active ? 600 : 500} 13px/18px ${Ak.font.text}`,
      textDecoration: 'none',
      transition: `all ${Ak.motion.fast}`,
    }}
       onMouseEnter={(e) => { if (!active) e.currentTarget.style.color = Ak.color.inkHi; }}
       onMouseLeave={(e) => { if (!active) e.currentTarget.style.color = Ak.color.ink; }}>
      {label}
    </a>
  );
}

function NavGroup({ label, children }) {
  return (
    <div style={{ marginBottom: 22 }}>
      <div style={{
        font: `600 11px/14px ${Ak.font.text}`,
        letterSpacing: 1.2, textTransform: 'uppercase',
        color: Ak.color.inkLo,
        padding: '0 14px 10px', marginBottom: 4,
      }}>{label}</div>
      <div>{children}</div>
    </div>
  );
}

function App() {
  const [tweaks, setTweak] = useTweaks(TWEAK_DEFAULTS);
  const [activeId, setActiveId] = React.useState('intro');

  // Apply font pairing + accent to tokens at runtime
  React.useEffect(() => {
    const fp = FONT_PAIRINGS[tweaks.fontPairing] || FONT_PAIRINGS['fraunces-jakarta'];
    Ak.font.display = fp.display;
    Ak.font.text = fp.text;

    const acc = ACCENT_OPTIONS[tweaks.accent] || ACCENT_OPTIONS.amber;
    Ak.color.brand = acc.brand;
    Ak.color.brandHi = acc.hi;
    Ak.color.brandLo = acc.lo;
    Ak.color.brandSoft = acc.soft;
    Ak.color.brandRing = acc.ring;
    Ak.color.onBrand = acc.onBrand;
    document.documentElement.style.setProperty('--m-display', fp.display);
    document.documentElement.style.setProperty('--m-text', fp.text);
    document.documentElement.style.setProperty('--m-brand', acc.brand);
  }, [tweaks.fontPairing, tweaks.accent]);

  // Scrollspy
  React.useEffect(() => {
    const ids = ['intro','colors','type','spacing','radius','icons',
      'buttons','inputs','cards','navigation','badges','timeline',
      'sheet','skeleton','swipe','cart','toast','empty'];
    const onScroll = () => {
      let current = 'intro';
      for (const id of ids) {
        const el = document.getElementById(id);
        if (el && el.getBoundingClientRect().top < 200) current = id;
      }
      setActiveId(current);
    };
    window.addEventListener('scroll', onScroll, { passive: true });
    onScroll();
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  const navGroups = [
    { label: 'Mulai', items: [{ id: 'intro', label: 'Pengantar' }] },
    { label: 'Fondasi', items: [
      { id: 'colors', label: 'Warna' },
      { id: 'type', label: 'Tipografi' },
      { id: 'spacing', label: 'Spasi' },
      { id: 'radius', label: 'Sudut & Elevasi' },
      { id: 'icons', label: 'Ikon' },
    ]},
    { label: 'Komponen', items: [
      { id: 'buttons', label: 'Tombol' },
      { id: 'inputs', label: 'Input' },
      { id: 'cards', label: 'Kartu' },
      { id: 'navigation', label: 'Navigasi' },
      { id: 'badges', label: 'Badge & Chip' },
      { id: 'timeline', label: 'Timeline' },
      { id: 'sheet', label: 'Bottom sheet' },
      { id: 'skeleton', label: 'Skeleton' },
      { id: 'cart', label: 'Floating cart' },
      { id: 'toast', label: 'Toast' },
      { id: 'empty', label: 'Empty state' },
    ]},
    { label: 'Khusus driver', items: [
      { id: 'swipe', label: 'Swipe to confirm' },
    ]},
  ];

  return (
    <div style={{
      display: 'grid',
      gridTemplateColumns: '260px 1fr',
      minHeight: '100vh',
      background: Ak.color.canvas,
      color: Ak.color.inkHi,
    }}>
      {/* Sidebar */}
      <aside style={{
        position: 'sticky', top: 0, alignSelf: 'start',
        height: '100vh', overflowY: 'auto',
        padding: '32px 16px 32px 24px',
        borderRight: `1px solid ${Ak.color.border}`,
        background: Ak.color.canvas,
      }}>
        <div style={{ padding: '0 14px 24px' }}>
          <div style={{
            font: `300 28px/30px ${Ak.font.display}`,
            color: Ak.color.inkHi, letterSpacing: -0.8,
          }}>Mapalus</div>
          <div style={{
            font: `500 12px/16px ${Ak.font.text}`, color: Ak.color.brand,
            marginTop: 4, letterSpacing: 0.4, textTransform: 'uppercase',
          }}>Design System · v1.0</div>
        </div>
        {navGroups.map(g => (
          <NavGroup key={g.label} label={g.label}>
            {g.items.map(it => (
              <NavItem key={it.id} href={`#${it.id}`} label={it.label} active={activeId === it.id}/>
            ))}
          </NavGroup>
        ))}
        <div style={{
          margin: '8px 14px 0',
          padding: 14,
          background: Ak.color.surface,
          border: `1px solid ${Ak.color.border}`,
          borderRadius: Ak.radius.md,
        }}>
          <div style={{ font: `600 12px/16px ${Ak.font.text}`, color: Ak.color.inkHi }}>Mode gelap</div>
          <div style={{ font: `400 11px/15px ${Ak.font.text}`, color: Ak.color.inkLo, marginTop: 4 }}>
            Sistem ini eksklusif mode gelap. Mobile-only, Bahasa Indonesia.
          </div>
        </div>
      </aside>

      {/* Content */}
      <main style={{ padding: '48px 56px 120px', maxWidth: 1100 }}>
        {/* Intro */}
        <section id="intro" style={{ scrollMarginTop: 24, marginBottom: 80 }}>
          <div style={{
            font: `600 11px/14px ${Ak.font.text}`,
            letterSpacing: 1.2, textTransform: 'uppercase',
            color: Ak.color.brand, marginBottom: 14,
          }}>Mapalus · Sistem Desain</div>
          <h1 style={{
            margin: 0,
            font: `300 56px/60px ${Ak.font.display}`,
            letterSpacing: -2,
            color: Ak.color.inkHi,
            maxWidth: 720,
          }}>Sederhana, hangat, dan beretika lokal Manado.</h1>
          <p style={{
            margin: '24px 0 0', maxWidth: 640,
            font: `400 17px/26px ${Ak.font.text}`,
            color: Ak.color.ink, textWrap: 'pretty',
          }}>
            Pondasi visual tunggal untuk seluruh aplikasi mobile Mapalus — pemesanan makanan,
            belanja, laundry, dan transportasi antar kota. Eksklusif mode gelap, satu bahasa
            (Bahasa Indonesia), satu aksen brand. Dibangun untuk dipanggil langsung di kode produk.
          </p>
          <div style={{ display: 'flex', gap: 8, marginTop: 28, flexWrap: 'wrap' }}>
            <DSTag tone="brand">Mode gelap eksklusif</DSTag>
            <DSTag tone="brand">Mobile only</DSTag>
            <DSTag>Bahasa Indonesia</DSTag>
            <DSTag>4pt grid</DSTag>
            <DSTag>Aksen tunggal</DSTag>
          </div>

          {/* Principles */}
          <div style={{
            display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 16, marginTop: 56,
          }}>
            {[
              { n: '01', t: 'Tenang', d: 'Permukaan gelap hangat. Tidak ada gradien yang berisik, tidak ada kilau berlebihan.' },
              { n: '02', t: 'Terarah', d: 'Satu aksen amber. Hanya untuk aksi utama, status aktif, dan momen kritis.' },
              { n: '03', t: 'Ringkas', d: 'Setiap komponen membawa beban kerja. Tidak ada dekorasi yang sekadar cantik.' },
            ].map(p => (
              <div key={p.n} style={{
                padding: 24,
                background: Ak.color.surface,
                border: `1px solid ${Ak.color.border}`,
                borderRadius: Ak.radius.lg,
              }}>
                <div style={{ font: `400 12px/16px ${Ak.font.mono}`, color: Ak.color.brand }}>{p.n}</div>
                <div style={{ font: `300 22px/26px ${Ak.font.display}`, color: Ak.color.inkHi, marginTop: 14, letterSpacing: -0.4 }}>{p.t}</div>
                <div style={{ font: `400 13px/19px ${Ak.font.text}`, color: Ak.color.ink, marginTop: 8, textWrap: 'pretty' }}>{p.d}</div>
              </div>
            ))}
          </div>
        </section>

        <FoundationsColor/>
        <FoundationsType/>
        <FoundationsSpacing/>
        <FoundationsRadius/>
        <FoundationsIcons/>

        <SectionButtons/>
        <SectionInputs/>
        <SectionCards/>
        <SectionNavigation/>
        <SectionBadges/>
        <SectionTimeline/>
        <SectionSheet/>
        <SectionSkeleton/>
        <SectionCart/>
        <SectionToast/>
        <SectionEmpty/>
        <SectionSwipe/>

        {/* Footer */}
        <div style={{
          marginTop: 80, paddingTop: 32,
          borderTop: `1px solid ${Ak.color.border}`,
          font: `400 13px/19px ${Ak.font.text}`,
          color: Ak.color.inkLo, textWrap: 'pretty', maxWidth: 600,
        }}>
          Mapalus Design System. Dibuat untuk Manado. Token, komponen, dan pola yang konsisten
          dipakai di seluruh aplikasi konsumen dan partner.
        </div>
      </main>

      {/* Tweaks panel */}
      <TweaksPanel>
        <TweakSection title="Pasangan font">
          <TweakSelect
            label="Font"
            value={tweaks.fontPairing}
            onChange={(v) => setTweak('fontPairing', v)}
            options={Object.entries(FONT_PAIRINGS).map(([k, v]) => ({ value: k, label: v.label }))}/>
        </TweakSection>
        <TweakSection title="Aksen brand">
          <TweakSelect
            label="Aksen"
            value={tweaks.accent}
            onChange={(v) => setTweak('accent', v)}
            options={Object.entries(ACCENT_OPTIONS).map(([k, v]) => ({ value: k, label: v.label }))}/>
        </TweakSection>
      </TweaksPanel>
    </div>
  );
}

ReactDOM.createRoot(document.getElementById('root')).render(<App/>);
