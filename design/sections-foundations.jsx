// Mapalus DS — Foundation sections (Colors, Type, Space, Radius, Elevation, Icons)

const Tk = window.MapalusTokens;

function FoundationsColor() {
  const surfaces = [
    { name: 'Canvas',       value: Tk.color.canvas,    token: 'color.canvas' },
    { name: 'Surface',      value: Tk.color.surface,   token: 'color.surface' },
    { name: 'Surface Alt',  value: Tk.color.surfaceAlt,token: 'color.surfaceAlt' },
    { name: 'Surface High', value: Tk.color.surfaceHi, token: 'color.surfaceHi' },
    { name: 'Border',       value: Tk.color.border,    token: 'color.border' },
    { name: 'Border Strong',value: Tk.color.borderStrong, token: 'color.borderStrong' },
  ];
  const ink = [
    { name: 'Ink High',  value: Tk.color.inkHi, token: 'color.inkHi', contrast: 'AAA on Surface' },
    { name: 'Ink',       value: Tk.color.ink,   token: 'color.ink',   contrast: 'AA on Surface' },
    { name: 'Ink Low',   value: Tk.color.inkLo, token: 'color.inkLo', contrast: 'Muted' },
    { name: 'Ink Dim',   value: Tk.color.inkDim,token: 'color.inkDim',contrast: 'Disabled' },
  ];
  const brand = [
    { name: 'Brand',      value: Tk.color.brand,    token: 'color.brand' },
    { name: 'Brand High', value: Tk.color.brandHi,  token: 'color.brandHi' },
    { name: 'Brand Low',  value: Tk.color.brandLo,  token: 'color.brandLo' },
    { name: 'On Brand',   value: Tk.color.onBrand,  token: 'color.onBrand' },
  ];
  const semantic = [
    { name: 'Success', value: Tk.color.success, token: 'color.success' },
    { name: 'Warning', value: Tk.color.warning, token: 'color.warning' },
    { name: 'Danger',  value: Tk.color.danger,  token: 'color.danger' },
    { name: 'Info',    value: Tk.color.info,    token: 'color.info' },
  ];
  const grid = (items) => (
    <div style={{
      display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(180px, 1fr))', gap: 12,
    }}>
      {items.map(c => (
        <Swatch key={c.name} name={c.name} value={c.value} tokenName={c.token} contrast={c.contrast}/>
      ))}
    </div>
  );
  return (
    <DSSection id="colors" kicker="Fondasi"
      title="Warna"
      lede="Palet gelap hangat dengan satu aksen amber. Charcoal #2C2E33 sebagai surface utama, didampingi gradasi yang lebih dalam dan lebih terang. Aksen amber digunakan secara hemat — hanya untuk CTA utama, status aktif, dan highlight kritis.">
      <DSBlock title="Permukaan" hint="Hierarki latar dari paling dalam ke paling tinggi">
        {grid(surfaces)}
      </DSBlock>
      <DSBlock title="Teks (Ink)" hint="Kontras teks pada permukaan gelap">
        {grid(ink)}
      </DSBlock>
      <DSBlock title="Brand" hint="Aksen tunggal — gunakan dengan bijak">
        {grid(brand)}
      </DSBlock>
      <DSBlock title="Semantik" hint="Status sistem">
        {grid(semantic)}
      </DSBlock>
    </DSSection>
  );
}

function FoundationsType() {
  const samples = {
    displayLg: 'Selamat datang',
    displayMd: 'Pesan dengan tenang',
    h1: 'Pesanan kamu',
    h2: 'Restoran terdekat',
    h3: 'Detail pengiriman',
    bodyLg: 'Mapalus menghubungkan kamu dengan layanan terbaik di Manado.',
    body: 'Kurir akan segera menjemput pesanan kamu dari toko.',
    bodyStrong: 'Total pembayaran',
    caption: 'Diperbarui 2 menit lalu',
    overline: 'Pengiriman aktif',
    button: 'Lanjutkan',
  };
  return (
    <DSSection id="type" kicker="Fondasi"
      title="Tipografi"
      lede="Fraunces (display, light) memberi nuansa editorial yang elegan. Plus Jakarta Sans (text) — buatan Indonesia — menjaga keterbacaan untuk seluruh UI. Hierarki tegas, tracking presisi.">
      <DSBlock title="Pasangan font">
        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 16 }}>
          <DSPanel>
            <div style={{ font: `300 56px/56px ${Tk.font.display}`, color: Tk.color.inkHi, letterSpacing: -2 }}>Aa</div>
            <div style={{ font: `600 13px/16px ${Tk.font.text}`, color: Tk.color.brand, marginTop: 14 }}>Display · Fraunces</div>
            <div style={{ font: `400 13px/18px ${Tk.font.text}`, color: Tk.color.inkLo, marginTop: 4 }}>
              Hanya untuk display besar dan judul layar penting.
            </div>
          </DSPanel>
          <DSPanel>
            <div style={{ font: `400 56px/56px ${Tk.font.text}`, color: Tk.color.inkHi, letterSpacing: -2 }}>Aa</div>
            <div style={{ font: `600 13px/16px ${Tk.font.text}`, color: Tk.color.brand, marginTop: 14 }}>Text · Plus Jakarta Sans</div>
            <div style={{ font: `400 13px/18px ${Tk.font.text}`, color: Tk.color.inkLo, marginTop: 4 }}>
              Seluruh UI — heading, body, label, caption.
            </div>
          </DSPanel>
        </div>
      </DSBlock>
      <DSBlock title="Skala">
        <DSPanel>
          {Object.entries(Tk.type).map(([key, spec]) => (
            <TypeRow key={key} name={key} spec={spec} sample={samples[key]}/>
          ))}
        </DSPanel>
      </DSBlock>
    </DSSection>
  );
}

function FoundationsSpacing() {
  const entries = Object.entries(Tk.space);
  return (
    <DSSection id="spacing" kicker="Fondasi"
      title="Spasi & Layout"
      lede="Grid 4 poin, ritme 8 poin. Setiap padding, margin, dan gap dipilih dari skala ini — tidak ada nilai liar.">
      <DSPanel>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
          {entries.map(([k, v]) => (
            <div key={k} style={{
              display: 'grid', gridTemplateColumns: '80px 80px 1fr',
              alignItems: 'center', gap: 16,
            }}>
              <span style={{ font: `600 13px/16px ${Tk.font.text}`, color: Tk.color.inkHi }}>space.{k}</span>
              <span style={{ font: `400 12px/16px ${Tk.font.mono}`, color: Tk.color.inkLo }}>{v}px</span>
              <div style={{ height: 12, width: v || 1, background: Tk.color.brand, borderRadius: 2 }}/>
            </div>
          ))}
        </div>
      </DSPanel>
    </DSSection>
  );
}

function FoundationsRadius() {
  const items = Object.entries(Tk.radius);
  return (
    <DSSection id="radius" kicker="Fondasi"
      title="Sudut & Elevasi"
      lede="Sudut lembut — tidak terlalu kaku, tidak terlalu manis. Elevasi memakai bayangan halus dan kilau dalam tipis untuk memberi kedalaman pada UI gelap.">
      <DSBlock title="Radius">
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(140px, 1fr))', gap: 12 }}>
          {items.map(([k, v]) => (
            <DSPanel key={k} style={{ padding: 16 }}>
              <div style={{
                height: 70, background: Tk.color.brandSoft,
                border: `1.5px solid ${Tk.color.brand}`,
                borderRadius: v === 999 ? 999 : v,
              }}/>
              <div style={{ marginTop: 12 }}>
                <div style={{ font: `600 13px/16px ${Tk.font.text}`, color: Tk.color.inkHi }}>radius.{k}</div>
                <div style={{ font: `400 11px/14px ${Tk.font.mono}`, color: Tk.color.inkLo, marginTop: 2 }}>{v === 999 ? 'pill' : `${v}px`}</div>
              </div>
            </DSPanel>
          ))}
        </div>
      </DSBlock>
      <DSBlock title="Elevasi">
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(180px, 1fr))', gap: 16 }}>
          {Object.entries(Tk.elevation).filter(([k]) => k !== 'glow').map(([k, v]) => (
            <div key={k}>
              <div style={{
                height: 100,
                background: Tk.color.surface,
                border: `1px solid ${Tk.color.border}`,
                borderRadius: Tk.radius.md,
                boxShadow: v,
                marginBottom: 10,
              }}/>
              <div style={{ font: `600 12px/16px ${Tk.font.text}`, color: Tk.color.inkHi }}>elevation.{k}</div>
            </div>
          ))}
        </div>
      </DSBlock>
    </DSSection>
  );
}

function FoundationsIcons() {
  const names = [
    'home','search','bag','user','bell','plus','minus','chevron','chevronDown','chevronLeft',
    'check','x','cutlery','basket','hanger','car','pin','clock','phone','chat','star','wallet',
    'settings','info','alert','box','inbox','map','arrowRight','filter','qris','cash',
  ];
  return (
    <DSSection id="icons" kicker="Fondasi"
      title="Ikon"
      lede="Ikon stroke 1.6px, ukuran dasar 24px, terminal bulat. Konsisten secara visual, terbaca pada layar kecil.">
      <DSPanel>
        <div style={{
          display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(110px, 1fr))', gap: 4,
        }}>
          {names.map(n => (
            <div key={n} style={{
              display: 'flex', flexDirection: 'column', alignItems: 'center',
              gap: 8, padding: 14,
              borderRadius: Tk.radius.md,
              transition: `background ${Tk.motion.fast}`,
            }} onMouseEnter={(e) => e.currentTarget.style.background = Tk.color.surfaceAlt}
               onMouseLeave={(e) => e.currentTarget.style.background = 'transparent'}>
              <Icon name={n} size={22} color={Tk.color.inkHi}/>
              <span style={{ font: `400 10px/12px ${Tk.font.mono}`, color: Tk.color.inkLo }}>{n}</span>
            </div>
          ))}
        </div>
      </DSPanel>
    </DSSection>
  );
}

Object.assign(window, {
  FoundationsColor, FoundationsType, FoundationsSpacing, FoundationsRadius, FoundationsIcons,
});
