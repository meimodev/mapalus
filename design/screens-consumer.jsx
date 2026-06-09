// Mapalus — Consumer screens (Auth + Home + Search)

const Cs = window.MapalusTokens;

// ───────── ONBOARDING ─────────
function ScrOnboarding() {
  return (
    <PhoneScreen>
      <div style={{ flex: 1, display: 'flex', flexDirection: 'column', padding: '0 24px' }}>
        <div style={{ flex: 1, display: 'flex', flexDirection: 'column', justifyContent: 'center' }}>
          {/* Mark */}
          <div style={{
            width: 72, height: 72, borderRadius: 20,
            background: Cs.color.brand,
            display: 'flex', alignItems: 'center', justifyContent: 'center',
            marginBottom: 32,
            boxShadow: '0 12px 32px rgba(245,149,0,0.35)',
          }}>
            <div style={{ font: `300 36px/40px ${Cs.font.display}`, color: Cs.color.onBrand, letterSpacing: -1 }}>M</div>
          </div>
          <div style={{ font: `300 36px/42px ${Cs.font.display}`, color: Cs.color.inkHi, letterSpacing: -1.4 }}>
            Halo, Manado.
          </div>
          <div style={{ font: `400 17px/26px ${Cs.font.text}`, color: Cs.color.ink, marginTop: 14, textWrap: 'pretty' }}>
            Pesan makanan, belanja kebutuhan, atur laundry, dan jadwalkan perjalanan antar kota — semua dalam satu aplikasi.
          </div>
        </div>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 10, paddingBottom: 24 }}>
          <MButton variant="primary" size="lg" full>Mulai sekarang</MButton>
          <MButton variant="tertiary" size="md" full>Saya sudah punya akun</MButton>
        </div>
      </div>
      <HomeIndicator/>
    </PhoneScreen>
  );
}

// ───────── LOGIN (phone + OTP) ─────────
function ScrLogin() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="" leading="back"/></div>
      <div style={{ padding: '8px 24px 24px', flex: 1, display: 'flex', flexDirection: 'column' }}>
        <div style={{ font: `300 28px/32px ${Cs.font.display}`, color: Cs.color.inkHi, letterSpacing: -0.8 }}>
          Masuk ke Mapalus
        </div>
        <div style={{ font: `400 14px/20px ${Cs.font.text}`, color: Cs.color.inkLo, marginTop: 8 }}>
          Masukkan nomor telepon kamu, kami akan kirim kode OTP via SMS.
        </div>
        <div style={{ marginTop: 32, display: 'flex', flexDirection: 'column', gap: 16 }}>
          <MField label="Nomor telepon" placeholder="0812 3456 7890" leading={
            <div style={{ display: 'flex', alignItems: 'center', gap: 6, paddingRight: 8, borderRight: `1px solid ${Cs.color.border}`, marginRight: 4, height: 24 }}>
              <span style={{ fontSize: 16 }}>🇮🇩</span>
              <span style={{ font: `500 14px/18px ${Cs.font.text}`, color: Cs.color.inkHi }}>+62</span>
            </div>
          }/>
        </div>
        <div style={{ flex: 1 }}/>
        <MButton variant="primary" size="lg" full>Kirim kode OTP</MButton>
        <div style={{ font: `400 11px/16px ${Cs.font.text}`, color: Cs.color.inkLo, textAlign: 'center', marginTop: 14, padding: '0 16px' }}>
          Dengan melanjutkan, kamu menyetujui <span style={{ color: Cs.color.brand }}>Syarat Layanan</span> dan <span style={{ color: Cs.color.brand }}>Kebijakan Privasi</span> Mapalus.
        </div>
      </div>
      <HomeIndicator/>
    </PhoneScreen>
  );
}

// ───────── OTP ─────────
function ScrOTP() {
  const digits = ['1','2','3','4',' ',' '];
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="" leading="back"/></div>
      <div style={{ padding: '8px 24px 24px', flex: 1, display: 'flex', flexDirection: 'column' }}>
        <div style={{ font: `300 28px/32px ${Cs.font.display}`, color: Cs.color.inkHi, letterSpacing: -0.8 }}>
          Masukkan kode OTP
        </div>
        <div style={{ font: `400 14px/20px ${Cs.font.text}`, color: Cs.color.inkLo, marginTop: 8 }}>
          Kode 6 digit telah dikirim ke <b style={{ color: Cs.color.inkHi }}>+62 812 3456 7890</b>.
        </div>
        <div style={{ display: 'flex', gap: 8, justifyContent: 'space-between', marginTop: 36 }}>
          {digits.map((d, i) => (
            <div key={i} style={{
              width: 46, height: 56,
              background: Cs.color.canvas,
              border: `1.5px solid ${i === 4 ? Cs.color.brand : Cs.color.border}`,
              boxShadow: i === 4 ? `0 0 0 4px ${Cs.color.brandRing}` : 'none',
              borderRadius: Cs.radius.md,
              display: 'flex', alignItems: 'center', justifyContent: 'center',
              font: `600 22px/28px ${Cs.font.text}`, color: Cs.color.inkHi,
            }}>{d.trim() ? d : (i === 4 ? <span style={{ width: 2, height: 24, background: Cs.color.brand }}/> : '')}</div>
          ))}
        </div>
        <div style={{ marginTop: 24, display: 'flex', justifyContent: 'center', gap: 4, font: `400 13px/18px ${Cs.font.text}`, color: Cs.color.inkLo }}>
          Tidak terima kode? <span style={{ color: Cs.color.brand, fontWeight: 600 }}>Kirim ulang (00:32)</span>
        </div>
        <div style={{ flex: 1 }}/>
        <MButton variant="primary" size="lg" full>Verifikasi</MButton>
      </div>
      <HomeIndicator/>
    </PhoneScreen>
  );
}

// ───────── HOME — focused on services ─────────
function ScrHome() {
  const services = [
    { icon: 'cutlery', label: 'Makanan',    sub: 'Khas Manado & sekitar' },
    { icon: 'basket',  label: 'Belanja',    sub: 'Sembako & kebutuhan' },
    { icon: 'hanger',  label: 'Laundry',    sub: 'Cuci, jemput, antar' },
    { icon: 'car',     label: 'Antar Kota', sub: 'Manado · Tomohon · Bitung' },
  ];
  return (
    <PhoneScreen>
      {/* Header — just location & profile */}
      <div style={{ padding: '4px 20px 0', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <div>
          <div style={{ font: `400 11px/14px ${Cs.font.text}`, color: Cs.color.inkLo, letterSpacing: 0.4, textTransform: 'uppercase' }}>Antar ke</div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 4, marginTop: 4 }}>
            <Icon name="pin" size={14} color={Cs.color.brand}/>
            <span style={{ font: `600 14px/18px ${Cs.font.text}`, color: Cs.color.inkHi }}>Megamas, Manado</span>
            <Icon name="chevronDown" size={14} color={Cs.color.inkLo}/>
          </div>
        </div>
        <button style={{
          width: 36, height: 36, borderRadius: '50%',
          background: 'transparent', border: `1px solid ${Cs.color.border}`,
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          color: Cs.color.inkHi, cursor: 'pointer', position: 'relative',
        }}>
          <Icon name="bell" size={16}/>
          <div style={{ position: 'absolute', top: 7, right: 9, width: 7, height: 7, background: Cs.color.brand, borderRadius: '50%' }}/>
        </button>
      </div>

      {/* Editorial greeting */}
      <div style={{ padding: '36px 20px 28px' }}>
        <div style={{ font: `300 32px/36px ${Cs.font.display}`, color: Cs.color.inkHi, letterSpacing: -1.2 }}>
          Selamat pagi,<br/>
          <span style={{ color: Cs.color.brand }}>Reza.</span>
        </div>
        <div style={{ font: `400 14px/20px ${Cs.font.text}`, color: Cs.color.inkLo, marginTop: 10, maxWidth: 280 }}>
          Mau pesan apa hari ini?
        </div>
      </div>

      {/* The four services — large, expressive */}
      <div style={{ padding: '0 16px', display: 'flex', flexDirection: 'column', gap: 10 }}>
        {services.map((s, i) => (
          <button key={s.label} style={{
            textAlign: 'left',
            padding: '18px 18px',
            background: Cs.color.surface,
            border: `1px solid ${Cs.color.border}`,
            borderRadius: Cs.radius.lg,
            display: 'flex', alignItems: 'center', gap: 14,
            cursor: 'pointer',
          }}>
            <div style={{
              width: 48, height: 48, borderRadius: 14,
              background: Cs.color.brandSoft,
              display: 'flex', alignItems: 'center', justifyContent: 'center',
              flexShrink: 0,
            }}>
              <Icon name={s.icon} size={24} color={Cs.color.brand} strokeWidth={1.8}/>
            </div>
            <div style={{ flex: 1 }}>
              <div style={{ font: `600 16px/20px ${Cs.font.text}`, color: Cs.color.inkHi, letterSpacing: -0.2 }}>{s.label}</div>
              <div style={{ font: `400 12px/16px ${Cs.font.text}`, color: Cs.color.inkLo, marginTop: 3 }}>{s.sub}</div>
            </div>
            <Icon name="arrowRight" size={16} color={Cs.color.inkLo}/>
          </button>
        ))}
      </div>

      {/* Recent activity — single row, quiet */}
      <div style={{ padding: '32px 20px 8px' }}>
        <div style={{ font: `600 11px/14px ${Cs.font.text}`, color: Cs.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase' }}>Pesan lagi</div>
      </div>
      <div style={{ padding: '0 20px 100px', display: 'flex', flexDirection: 'column' }}>
        {[
          { name: 'Tinutuan Komplit', meta: '2× · Rp 64.000', icon: 'cutlery' },
          { name: 'Cuci kering 4kg',  meta: 'Laundry · Rp 45.000', icon: 'hanger' },
        ].map((r, i) => (
          <div key={i} style={{
            display: 'flex', alignItems: 'center', gap: 12,
            padding: '14px 0',
            borderBottom: i === 0 ? `1px solid ${Cs.color.border}` : 'none',
          }}>
            <div style={{ width: 36, height: 36, borderRadius: 10, background: Cs.color.surfaceAlt, color: Cs.color.inkHi, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
              <Icon name={r.icon} size={16}/>
            </div>
            <div style={{ flex: 1 }}>
              <div style={{ font: `500 13px/18px ${Cs.font.text}`, color: Cs.color.inkHi }}>{r.name}</div>
              <div style={{ font: `400 11px/14px ${Cs.font.text}`, color: Cs.color.inkLo, marginTop: 2 }}>{r.meta}</div>
            </div>
            <span style={{ font: `600 12px/16px ${Cs.font.text}`, color: Cs.color.brand }}>Pesan</span>
          </div>
        ))}
      </div>

      {/* Tab bar pinned */}
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0 }}>
        <MTabBar active="home"/>
      </div>
    </PhoneScreen>
  );
}

// ───────── SEARCH ─────────
function ScrSearch() {
  return (
    <PhoneScreen>
      <div style={{ padding: '8px 16px 12px', display: 'flex', alignItems: 'center', gap: 10 }}>
        <button style={{
          width: 40, height: 40, borderRadius: '50%',
          background: Cs.color.surface, border: `1px solid ${Cs.color.border}`,
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          color: Cs.color.inkHi, cursor: 'pointer',
        }}><Icon name="chevronLeft" size={18}/></button>
        <div style={{ flex: 1 }}><MSearch placeholder="Cari di Mapalus" value="tinutuan" onChange={()=>{}}/></div>
      </div>

      <div style={{ padding: '0 16px', display: 'flex', gap: 8, overflowX: 'auto' }}>
        {['Semua', 'Makanan', 'Belanja', 'Laundry', 'Rute'].map((c, i) => (
          <MChip key={c} active={i === 0}>{c}</MChip>
        ))}
      </div>

      <ScreenSectionTitle>Hasil populer</ScreenSectionTitle>
      <div style={{ padding: '0 16px', display: 'flex', flexDirection: 'column', gap: 0 }}>
        {[
          { type: 'Makanan', name: 'Tinutuan Komplit', detail: 'Warung Tinutuan Megamas · Rp 32.000', icon: 'cutlery' },
          { type: 'Toko', name: 'RM Wakeke Ibu Lin', detail: 'Seafood · 2.4 km', icon: 'cutlery' },
          { type: 'Makanan', name: 'Cakalang Fufu Suwir', detail: 'Dapur Mama Maya · Rp 45.000', icon: 'cutlery' },
          { type: 'Pencarian', name: 'tinutuan goreng', detail: 'Pencarian terbaru', icon: 'clock' },
        ].map((r, i) => (
          <div key={i} style={{
            display: 'flex', alignItems: 'center', gap: 12,
            padding: '14px 0',
            borderBottom: `1px solid ${Cs.color.border}`,
          }}>
            <div style={{
              width: 40, height: 40, borderRadius: 10,
              background: Cs.color.surfaceAlt,
              display: 'flex', alignItems: 'center', justifyContent: 'center',
              color: Cs.color.inkLo,
            }}><Icon name={r.icon} size={18}/></div>
            <div style={{ flex: 1 }}>
              <div style={{ font: `400 11px/14px ${Cs.font.text}`, color: Cs.color.brand, textTransform: 'uppercase', letterSpacing: 0.6 }}>{r.type}</div>
              <div style={{ font: `600 14px/18px ${Cs.font.text}`, color: Cs.color.inkHi, marginTop: 2 }}>{r.name}</div>
              <div style={{ font: `400 12px/16px ${Cs.font.text}`, color: Cs.color.inkLo, marginTop: 2 }}>{r.detail}</div>
            </div>
            <Icon name="arrowRight" size={16} color={Cs.color.inkLo}/>
          </div>
        ))}
      </div>
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0 }}><MTabBar active="search"/></div>
    </PhoneScreen>
  );
}

Object.assign(window, { ScrOnboarding, ScrLogin, ScrOTP, ScrHome, ScrSearch });
