// Mapalus — Pesanan (orders) detail screens + Profil children

const Os = window.MapalusTokens;

// ───────── PESANAN — DETAIL (selesai/active) ─────────
function ScrOrderDetail() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Detail pesanan" leading="back" trailing={
        <button style={{ width: 40, height: 40, borderRadius: '50%', background: Os.color.surface, border: `1px solid ${Os.color.border}`, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Os.color.inkHi, cursor: 'pointer' }}><Icon name="chat" size={16}/></button>
      }/></div>
      <div style={{ padding: '0 16px 100px' }}>
        {/* Status banner */}
        <div style={{ padding: 16, background: Os.color.brandSoft, border: `1px solid ${Os.color.brand}`, borderRadius: Os.radius.lg }}>
          <MBadge tone="brand">Dalam perjalanan</MBadge>
          <div style={{ font: `300 22px/26px ${Os.font.display}`, color: Os.color.inkHi, marginTop: 10, letterSpacing: -0.4 }}>Tiba sekitar 13:10</div>
          <div style={{ font: `400 12px/16px ${Os.font.text}`, color: Os.color.ink, marginTop: 4 }}>Kurir 8 menit lagi</div>
          <button style={{ marginTop: 12, padding: '10px 14px', background: Os.color.brand, color: Os.color.onBrand, border: 'none', borderRadius: 999, font: `700 12px/16px ${Os.font.text}`, cursor: 'pointer', display: 'inline-flex', alignItems: 'center', gap: 6 }}>
            <Icon name="map" size={14}/> Lacak di peta
          </button>
        </div>

        {/* Order id */}
        <div style={{ marginTop: 16, padding: 12, background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.md, display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
          <div>
            <div style={{ font: `400 11px/14px ${Os.font.text}`, color: Os.color.inkLo }}>ID Pesanan</div>
            <div style={{ font: `600 13px/18px ${Os.font.text}`, color: Os.color.inkHi, fontFamily: Os.font.mono, marginTop: 2 }}>MPL-29481</div>
          </div>
          <button style={{ font: `600 12px/16px ${Os.font.text}`, color: Os.color.brand, background: 'transparent', border: 'none', cursor: 'pointer' }}>Salin</button>
        </div>

        {/* Merchant */}
        <div style={{ marginTop: 12, padding: 14, background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.md, display: 'flex', alignItems: 'center', gap: 10 }}>
          <div style={{ width: 40, height: 40, borderRadius: 10, background: Os.color.brandSoft, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Os.color.brand }}><Icon name="cutlery" size={18}/></div>
          <div style={{ flex: 1 }}>
            <div style={{ font: `600 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>Warung Tinutuan Megamas</div>
            <div style={{ font: `400 11px/14px ${Os.font.text}`, color: Os.color.inkLo, marginTop: 2 }}>Khas Manado · 1.2 km</div>
          </div>
          <Icon name="chevron" size={14} color={Os.color.inkLo}/>
        </div>

        {/* Driver */}
        <div style={{ marginTop: 12, padding: 14, background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.md, display: 'flex', alignItems: 'center', gap: 12 }}>
          <div style={{ width: 40, height: 40, borderRadius: '50%', background: Os.color.surfaceHi, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Os.color.inkHi, font: `600 14px/18px ${Os.font.text}` }}>RT</div>
          <div style={{ flex: 1 }}>
            <div style={{ font: `600 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>Roy Tampilang</div>
            <div style={{ font: `400 11px/14px ${Os.font.text}`, color: Os.color.inkLo, marginTop: 2, display: 'flex', alignItems: 'center', gap: 4 }}>
              <Icon name="star" size={11} color={Os.color.brand}/> 4.9 · DB 2841 KU
            </div>
          </div>
          <button style={{ width: 36, height: 36, borderRadius: '50%', background: Os.color.surfaceAlt, border: `1px solid ${Os.color.border}`, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Os.color.inkHi, cursor: 'pointer' }}><Icon name="chat" size={16}/></button>
          <button style={{ width: 36, height: 36, borderRadius: '50%', background: Os.color.brand, color: Os.color.onBrand, border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer' }}><Icon name="phone" size={16}/></button>
        </div>

        {/* Address */}
        <div style={{ marginTop: 16, font: `600 11px/14px ${Os.font.text}`, color: Os.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase', marginBottom: 8 }}>Alamat pengiriman</div>
        <div style={{ padding: 14, background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.md, display: 'flex', alignItems: 'flex-start', gap: 10 }}>
          <Icon name="pin" size={18} color={Os.color.brand}/>
          <div style={{ flex: 1 }}>
            <div style={{ font: `600 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>Jl. Piere Tendean, Megamas</div>
            <div style={{ font: `400 12px/16px ${Os.font.text}`, color: Os.color.inkLo, marginTop: 2 }}>Depan minimarket, lt. 2 · Manado 95111</div>
          </div>
        </div>

        {/* Items */}
        <div style={{ marginTop: 16, font: `600 11px/14px ${Os.font.text}`, color: Os.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase', marginBottom: 8 }}>Item pesanan</div>
        <div style={{ background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.md, overflow: 'hidden' }}>
          {[
            { qty: 2, name: 'Tinutuan Komplit', harga: 64000 },
            { qty: 1, name: 'Es Kelapa Muda Selasih', harga: 18000 },
            { qty: 1, name: 'Sambal Roa', harga: 19000 },
          ].map((it, i) => (
            <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 10, padding: 12, borderTop: i === 0 ? 'none' : `1px solid ${Os.color.border}` }}>
              <div style={{ width: 32, height: 32, borderRadius: 8, background: Os.color.surfaceAlt, display: 'flex', alignItems: 'center', justifyContent: 'center', font: `700 12px/14px ${Os.font.text}`, color: Os.color.brand }}>{it.qty}×</div>
              <div style={{ flex: 1, font: `500 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>{it.name}</div>
              <div style={{ font: `600 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>Rp {it.harga.toLocaleString('id-ID')}</div>
            </div>
          ))}
        </div>

        {/* Summary */}
        <div style={{ marginTop: 12, padding: 14, background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.md }}>
          {[
            { l: 'Subtotal', v: 'Rp 101.000' },
            { l: 'Pengiriman', v: 'Rp 8.000' },
            { l: 'Layanan', v: 'Rp 2.000' },
            { l: 'Diskon TINU30', v: '− Rp 14.000', accent: true },
          ].map((r, i) => (
            <div key={i} style={{ display: 'flex', justifyContent: 'space-between', padding: '4px 0', font: `400 13px/18px ${Os.font.text}`, color: r.accent ? Os.color.brand : Os.color.ink }}>
              <span>{r.l}</span><span style={{ fontWeight: r.accent ? 700 : 400 }}>{r.v}</span>
            </div>
          ))}
          <div style={{ height: 1, background: Os.color.border, margin: '8px 0' }}/>
          <div style={{ display: 'flex', justifyContent: 'space-between', font: `700 15px/20px ${Os.font.text}`, color: Os.color.inkHi }}>
            <span>Total · QRIS</span><span>Rp 97.000</span>
          </div>
        </div>

        {/* Actions */}
        <div style={{ marginTop: 16, display: 'flex', flexDirection: 'column', gap: 8 }}>
          <MButton variant="secondary" size="md" full>Bantuan tentang pesanan ini</MButton>
          <MButton variant="tertiary" size="md" full>Batalkan pesanan</MButton>
        </div>
      </div>
    </PhoneScreen>
  );
}

// ───────── PESANAN — RATING (selesai) ─────────
function ScrOrderRate() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="" leading="back"/></div>
      <div style={{ padding: '0 24px 24px' }}>
        <div style={{ font: `300 28px/32px ${Os.font.display}`, color: Os.color.inkHi, letterSpacing: -0.8 }}>
          Bagaimana pesananmu?
        </div>
        <div style={{ font: `400 13px/20px ${Os.font.text}`, color: Os.color.inkLo, marginTop: 6 }}>
          Warung Tinutuan Megamas · 3 item
        </div>
      </div>

      {/* Merchant rating */}
      <div style={{ margin: '0 16px 12px', padding: 16, background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.lg }}>
        <div style={{ font: `600 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>Rating untuk merchant</div>
        <div style={{ display: 'flex', gap: 6, marginTop: 12, justifyContent: 'center' }}>
          {[1,2,3,4,5].map(i => (
            <Icon key={i} name="star" size={36} color={i <= 4 ? Os.color.brand : Os.color.borderStrong}/>
          ))}
        </div>
        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginTop: 14 }}>
          {['Rasa enak', 'Porsi pas', 'Kemasan rapi', 'Tepat waktu'].map((t, i) => (
            <MChip key={t} active={i === 0 || i === 2}>{t}</MChip>
          ))}
        </div>
      </div>

      {/* Driver rating */}
      <div style={{ margin: '0 16px 12px', padding: 16, background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.lg }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 12 }}>
          <div style={{ width: 36, height: 36, borderRadius: '50%', background: Os.color.surfaceHi, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Os.color.inkHi, font: `600 14px/18px ${Os.font.text}` }}>RT</div>
          <div style={{ flex: 1 }}>
            <div style={{ font: `600 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>Roy Tampilang</div>
            <div style={{ font: `400 11px/14px ${Os.font.text}`, color: Os.color.inkLo }}>Driver kamu</div>
          </div>
        </div>
        <div style={{ display: 'flex', gap: 6, justifyContent: 'center' }}>
          {[1,2,3,4,5].map(i => (
            <Icon key={i} name="star" size={32} color={i <= 5 ? Os.color.brand : Os.color.borderStrong}/>
          ))}
        </div>
      </div>

      {/* Comment */}
      <div style={{ padding: '0 16px 16px' }}>
        <MField label="Tulis ulasan (opsional)" placeholder="Ceritakan pengalaman pesanmu" multiline/>
      </div>

      <div style={{ position: 'absolute', left: 16, right: 16, bottom: 16, display: 'flex', gap: 8 }}>
        <MButton variant="tertiary" size="lg" full>Lewati</MButton>
        <MButton variant="primary" size="lg" full>Kirim ulasan</MButton>
      </div>
    </PhoneScreen>
  );
}

// ───────── PESANAN — BANTUAN/COMPLAIN ─────────
function ScrOrderHelp() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Bantuan pesanan" leading="back"/></div>
      <div style={{ padding: '0 24px 16px' }}>
        <div style={{ font: `400 12px/16px ${Os.font.text}`, color: Os.color.inkLo }}>Pesanan #MPL-29481</div>
        <div style={{ font: `300 24px/28px ${Os.font.display}`, color: Os.color.inkHi, marginTop: 4, letterSpacing: -0.6 }}>Apa yang bisa kami bantu?</div>
      </div>
      <div style={{ padding: '0 16px', display: 'flex', flexDirection: 'column', gap: 8 }}>
        {[
          { icon: 'cutlery', label: 'Pesanan tidak sesuai', detail: 'Item kurang, salah, atau rusak' },
          { icon: 'clock', label: 'Pesanan terlambat', detail: 'Lebih lama dari estimasi' },
          { icon: 'pin', label: 'Salah alamat / lokasi', detail: 'Driver kesulitan menemukan kamu' },
          { icon: 'phone', label: 'Tidak bisa hubungi driver', detail: 'Telepon / chat tidak terjawab' },
          { icon: 'wallet', label: 'Masalah pembayaran', detail: 'Refund atau saldo tidak masuk' },
          { icon: 'info', label: 'Lainnya', detail: 'Saya akan jelaskan masalahnya' },
        ].map((r, i) => (
          <button key={i} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 14, background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.md, cursor: 'pointer', textAlign: 'left' }}>
            <div style={{ width: 36, height: 36, borderRadius: 10, background: Os.color.brandSoft, color: Os.color.brand, display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name={r.icon} size={16}/></div>
            <div style={{ flex: 1 }}>
              <div style={{ font: `600 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>{r.label}</div>
              <div style={{ font: `400 11px/14px ${Os.font.text}`, color: Os.color.inkLo, marginTop: 2 }}>{r.detail}</div>
            </div>
            <Icon name="chevron" size={14} color={Os.color.inkLo}/>
          </button>
        ))}
      </div>
    </PhoneScreen>
  );
}

// ───────── PESANAN — CANCELLED ─────────
function ScrOrderCancelled() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Detail pesanan" leading="back"/></div>
      <div style={{ padding: '0 16px 24px' }}>
        <div style={{ padding: 16, background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.lg }}>
          <MBadge tone="neutral">Dibatalkan</MBadge>
          <div style={{ font: `300 22px/26px ${Os.font.display}`, color: Os.color.inkHi, marginTop: 10, letterSpacing: -0.4 }}>Pesanan dibatalkan</div>
          <div style={{ font: `400 12px/18px ${Os.font.text}`, color: Os.color.inkLo, marginTop: 6, textWrap: 'pretty' }}>
            Dibatalkan oleh kamu pada 3 Mei, 14:22. Refund Rp 62.000 sudah dikembalikan ke OVO dalam 1×24 jam.
          </div>
        </div>
        <div style={{ marginTop: 16, padding: 14, background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.md, display: 'flex', alignItems: 'center', gap: 10 }}>
          <Icon name="basket" size={18} color={Os.color.brand}/>
          <div style={{ flex: 1 }}>
            <div style={{ font: `600 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>Toko Sembako Pak Hen</div>
            <div style={{ font: `400 11px/14px ${Os.font.text}`, color: Os.color.inkLo, marginTop: 2 }}>6 item · Rp 62.000</div>
          </div>
        </div>
        <div style={{ marginTop: 16 }}>
          <MButton variant="primary" size="lg" full>Pesan ulang</MButton>
        </div>
      </div>
    </PhoneScreen>
  );
}

// ───────── PROFIL — EDIT ─────────
function ScrProfileEdit() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Edit profil" leading="back" trailing={
        <button style={{ font: `600 13px/18px ${Os.font.text}`, color: Os.color.brand, background: 'transparent', border: 'none', cursor: 'pointer' }}>Simpan</button>
      }/></div>
      <div style={{ padding: '8px 24px 16px', display: 'flex', flexDirection: 'column', alignItems: 'center' }}>
        <div style={{ position: 'relative' }}>
          <div style={{ width: 96, height: 96, borderRadius: '50%', background: `linear-gradient(135deg, ${Os.color.brand}, ${Os.color.brandLo})`, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Os.color.onBrand, font: `700 36px/40px ${Os.font.text}` }}>RP</div>
          <button style={{ position: 'absolute', bottom: 0, right: 0, width: 32, height: 32, borderRadius: '50%', background: Os.color.brand, color: Os.color.onBrand, border: `3px solid ${Os.color.canvas}`, display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer' }}><Icon name="camera" size={14}/></button>
        </div>
      </div>
      <div style={{ padding: '8px 16px', display: 'flex', flexDirection: 'column', gap: 14 }}>
        <MField label="Nama lengkap" value="Reza Pratama"/>
        <MField label="Nomor telepon" value="+62 812 3456 7890" trailing={<MBadge tone="success" small>Terverifikasi</MBadge>}/>
        <MField label="Email" placeholder="reza@email.com" value="reza.pratama@gmail.com"/>
        <MField label="Tanggal lahir" placeholder="dd / mm / yyyy" trailing={<Icon name="clock" size={14} color={Os.color.inkLo}/>}/>
        <div>
          <div style={{ font: `600 13px/16px ${Os.font.text}`, color: Os.color.ink, marginBottom: 8 }}>Jenis kelamin</div>
          <div style={{ display: 'flex', gap: 8 }}>
            {['Laki-laki', 'Perempuan', 'Lainnya'].map((g, i) => (
              <button key={g} style={{ flex: 1, padding: '12px 0', background: i === 0 ? Os.color.brandSoft : Os.color.surface, border: `1.5px solid ${i === 0 ? Os.color.brand : Os.color.border}`, borderRadius: Os.radius.md, font: `${i === 0 ? 700 : 500} 13px/18px ${Os.font.text}`, color: Os.color.inkHi, cursor: 'pointer' }}>{g}</button>
            ))}
          </div>
        </div>
      </div>
    </PhoneScreen>
  );
}

// ───────── PROFIL — ALAMAT TERSIMPAN ─────────
function ScrSavedAddresses() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Alamat tersimpan" leading="back"/></div>
      <div style={{ padding: '0 16px', display: 'flex', flexDirection: 'column', gap: 10 }}>
        {[
          { tag: 'Rumah', icon: 'home', addr: 'Jl. Piere Tendean, Megamas Blok B-12', detail: 'Manado, Sulut · default', primary: true },
          { tag: 'Kantor', icon: 'box', addr: 'Mantos 3 Lt. 4, Boulevard', detail: 'Manado, Sulut' },
          { tag: 'Rumah ortu', icon: 'pin', addr: 'Jl. Sam Ratulangi 88, Tomohon', detail: 'Tomohon, Sulut' },
        ].map((a, i) => (
          <div key={i} style={{ padding: 14, background: Os.color.surface, border: `1px solid ${a.primary ? Os.color.brand : Os.color.border}`, borderRadius: Os.radius.lg, display: 'flex', alignItems: 'flex-start', gap: 12 }}>
            <div style={{ width: 36, height: 36, borderRadius: 10, background: Os.color.brandSoft, color: Os.color.brand, display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}><Icon name={a.icon} size={16}/></div>
            <div style={{ flex: 1 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                <span style={{ font: `700 14px/18px ${Os.font.text}`, color: Os.color.inkHi }}>{a.tag}</span>
                {a.primary && <MBadge tone="brand" small>Utama</MBadge>}
              </div>
              <div style={{ font: `400 12px/18px ${Os.font.text}`, color: Os.color.ink, marginTop: 4, textWrap: 'pretty' }}>{a.addr}</div>
              <div style={{ font: `400 11px/14px ${Os.font.text}`, color: Os.color.inkLo, marginTop: 2 }}>{a.detail}</div>
            </div>
            <button style={{ background: 'transparent', border: 'none', color: Os.color.inkLo, cursor: 'pointer', padding: 6 }}><Icon name="settings" size={16}/></button>
          </div>
        ))}
      </div>
      <div style={{ position: 'absolute', left: 16, right: 16, bottom: 16 }}>
        <MButton variant="primary" size="lg" full leading={<Icon name="plus" size={18} strokeWidth={2.4}/>}>Tambah alamat baru</MButton>
      </div>
    </PhoneScreen>
  );
}

// ───────── PROFIL — METODE PEMBAYARAN ─────────
function ScrPaymentMethods() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Metode pembayaran" leading="back"/></div>
      {/* E-wallets */}
      <div style={{ padding: '0 16px 12px' }}>
        <div style={{ font: `600 11px/14px ${Os.font.text}`, color: Os.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase', marginBottom: 10 }}>E-wallet terhubung</div>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
          {[
            { icon: 'wallet', name: 'OVO', acc: '+62 ••• 7890', saldo: 'Rp 245.000', primary: true },
            { icon: 'wallet', name: 'DANA', acc: '+62 ••• 7890', saldo: 'Rp 88.500' },
          ].map((p, i) => (
            <div key={i} style={{ padding: 14, background: Os.color.surface, border: `1px solid ${p.primary ? Os.color.brand : Os.color.border}`, borderRadius: Os.radius.md, display: 'flex', alignItems: 'center', gap: 12 }}>
              <div style={{ width: 40, height: 40, borderRadius: 10, background: Os.color.brand, color: Os.color.onBrand, display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name={p.icon} size={18}/></div>
              <div style={{ flex: 1 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                  <span style={{ font: `700 14px/18px ${Os.font.text}`, color: Os.color.inkHi }}>{p.name}</span>
                  {p.primary && <MBadge tone="brand" small>Utama</MBadge>}
                </div>
                <div style={{ font: `400 11px/14px ${Os.font.text}`, color: Os.color.inkLo, marginTop: 2 }}>{p.acc}</div>
              </div>
              <div style={{ font: `600 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>{p.saldo}</div>
            </div>
          ))}
        </div>
      </div>

      {/* Other */}
      <div style={{ padding: '8px 16px 12px' }}>
        <div style={{ font: `600 11px/14px ${Os.font.text}`, color: Os.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase', marginBottom: 10 }}>Metode lain</div>
        <div style={{ background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.lg, overflow: 'hidden' }}>
          {[
            { icon: 'qris', name: 'QRIS', detail: 'Scan dari aplikasi pembayaran' },
            { icon: 'cash', name: 'Tunai', detail: 'Bayar saat pesanan tiba' },
          ].map((p, i) => (
            <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 14, borderTop: i === 0 ? 'none' : `1px solid ${Os.color.border}` }}>
              <div style={{ width: 32, height: 32, borderRadius: 8, background: Os.color.surfaceAlt, color: Os.color.inkHi, display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name={p.icon} size={16}/></div>
              <div style={{ flex: 1 }}>
                <div style={{ font: `600 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>{p.name}</div>
                <div style={{ font: `400 11px/14px ${Os.font.text}`, color: Os.color.inkLo, marginTop: 2 }}>{p.detail}</div>
              </div>
            </div>
          ))}
        </div>
      </div>

      <div style={{ position: 'absolute', left: 16, right: 16, bottom: 16 }}>
        <MButton variant="secondary" size="lg" full leading={<Icon name="plus" size={18} strokeWidth={2.4}/>}>Hubungkan e-wallet baru</MButton>
      </div>
    </PhoneScreen>
  );
}

// ───────── PROFIL — VOUCHER SAYA ─────────
function ScrVouchers() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Voucher saya" leading="back"/></div>
      <div style={{ padding: '0 16px 12px' }}>
        <div style={{ display: 'flex', gap: 8, marginBottom: 14 }}>
          {['Aktif', 'Terpakai', 'Kedaluwarsa'].map((t, i) => (
            <button key={t} style={{ flex: 1, padding: '10px 0', background: i === 0 ? Os.color.surface : 'transparent', border: `1px solid ${i === 0 ? Os.color.border : 'transparent'}`, borderRadius: Os.radius.md, font: `${i === 0 ? 700 : 500} 12px/16px ${Os.font.text}`, color: i === 0 ? Os.color.inkHi : Os.color.inkLo, cursor: 'pointer' }}>{t}</button>
          ))}
        </div>
        <button style={{ width: '100%', padding: 12, background: Os.color.surface, border: `1px dashed ${Os.color.borderStrong}`, borderRadius: Os.radius.md, display: 'flex', alignItems: 'center', gap: 10, cursor: 'pointer', textAlign: 'left', marginBottom: 14 }}>
          <Icon name="ticket" size={16} color={Os.color.brand}/>
          <span style={{ flex: 1, font: `600 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>Punya kode voucher?</span>
          <span style={{ font: `600 12px/16px ${Os.font.text}`, color: Os.color.brand }}>Tukar</span>
        </button>

        <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
          {[
            { code: 'TINU30', title: 'Diskon 30% Tinutuan', sub: 'Berlaku di Warung Tinutuan Megamas', exp: 'Berakhir 12 Mei', cap: 'Maks. Rp 15.000' },
            { code: 'GROSIR50', title: 'Belanja hemat 50%', sub: 'Min. transaksi Rp 100.000', exp: 'Berakhir 30 Mei', cap: 'Maks. Rp 25.000' },
            { code: 'LAUNDRY10K', title: 'Laundry potongan Rp 10.000', sub: 'Layanan apa saja', exp: 'Berakhir 9 Mei', cap: 'Maks. 1× pakai' },
          ].map((v, i) => (
            <div key={i} style={{ position: 'relative', padding: 14, background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.lg, display: 'flex', alignItems: 'center', gap: 12, overflow: 'hidden' }}>
              <div style={{ width: 56, height: 56, borderRadius: 14, background: Os.color.brand, color: Os.color.onBrand, display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}><Icon name="ticket" size={26}/></div>
              <div style={{ flex: 1 }}>
                <div style={{ font: `700 14px/18px ${Os.font.text}`, color: Os.color.inkHi }}>{v.title}</div>
                <div style={{ font: `400 12px/16px ${Os.font.text}`, color: Os.color.ink, marginTop: 2 }}>{v.sub}</div>
                <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginTop: 6, font: `500 11px/14px ${Os.font.text}`, color: Os.color.inkLo }}>
                  <span style={{ fontFamily: Os.font.mono, color: Os.color.brand, padding: '2px 6px', background: Os.color.brandSoft, borderRadius: 4, letterSpacing: 0.6 }}>{v.code}</span>
                  <span>·</span>
                  <span>{v.exp}</span>
                </div>
              </div>
            </div>
          ))}
        </div>
      </div>
    </PhoneScreen>
  );
}

// ───────── PROFIL — NOTIFIKASI ─────────
function ScrNotifPrefs() {
  const Row = ({ title, sub, on }) => (
    <div style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 14 }}>
      <div style={{ flex: 1 }}>
        <div style={{ font: `500 14px/18px ${Os.font.text}`, color: Os.color.inkHi }}>{title}</div>
        {sub && <div style={{ font: `400 11px/14px ${Os.font.text}`, color: Os.color.inkLo, marginTop: 2 }}>{sub}</div>}
      </div>
      <div style={{ width: 44, height: 26, background: on ? Os.color.brand : Os.color.surfaceHi, borderRadius: 13, padding: 2, display: 'flex', justifyContent: on ? 'flex-end' : 'flex-start', transition: 'all 0.2s' }}>
        <div style={{ width: 22, height: 22, borderRadius: '50%', background: on ? Os.color.onBrand : Os.color.inkLo }}/>
      </div>
    </div>
  );
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Notifikasi" leading="back"/></div>
      {[
        { title: 'Pesanan', items: [
          { t: 'Status pesanan', s: 'Konfirmasi, dimasak, di jalan, tiba', on: true },
          { t: 'Pesan dari driver', s: 'Chat & panggilan masuk', on: true },
          { t: 'Pesanan dijadwalkan', s: 'Pengingat sebelum slot dimulai', on: true },
        ]},
        { title: 'Promo & Voucher', items: [
          { t: 'Voucher baru', s: 'Saat ada voucher untuk kamu', on: true },
          { t: 'Promo akhir pekan', s: 'Diskon mingguan dari Mapalus', on: false },
          { t: 'Email pemasaran', s: 'Newsletter bulanan', on: false },
        ]},
      ].map((sec, i) => (
        <div key={i} style={{ padding: '8px 16px 8px' }}>
          <div style={{ font: `600 11px/14px ${Os.font.text}`, color: Os.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase', padding: '4px 4px 8px' }}>{sec.title}</div>
          <div style={{ background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.lg, overflow: 'hidden' }}>
            {sec.items.map((it, j) => (
              <div key={j} style={{ borderTop: j === 0 ? 'none' : `1px solid ${Os.color.border}` }}>
                <Row title={it.t} sub={it.s} on={it.on}/>
              </div>
            ))}
          </div>
        </div>
      ))}
    </PhoneScreen>
  );
}

// ───────── PROFIL — BANTUAN / FAQ ─────────
function ScrHelp() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Pusat bantuan" leading="back"/></div>
      <div style={{ padding: '0 16px 12px' }}>
        <MSearch placeholder="Cari topik bantuan"/>
      </div>
      <div style={{ padding: '8px 16px 12px' }}>
        <div style={{ font: `600 11px/14px ${Os.font.text}`, color: Os.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase', marginBottom: 10 }}>Kategori</div>
        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8 }}>
          {[
            { icon: 'cutlery', label: 'Makanan & Belanja' },
            { icon: 'hanger', label: 'Laundry' },
            { icon: 'car', label: 'Antar Kota' },
            { icon: 'wallet', label: 'Pembayaran' },
            { icon: 'user', label: 'Akun' },
            { icon: 'ticket', label: 'Voucher' },
          ].map(c => (
            <button key={c.label} style={{ padding: 14, background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.md, display: 'flex', alignItems: 'center', gap: 10, cursor: 'pointer', textAlign: 'left' }}>
              <div style={{ width: 32, height: 32, borderRadius: 8, background: Os.color.brandSoft, color: Os.color.brand, display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name={c.icon} size={16}/></div>
              <div style={{ flex: 1, font: `600 12px/16px ${Os.font.text}`, color: Os.color.inkHi }}>{c.label}</div>
            </button>
          ))}
        </div>
      </div>
      <div style={{ padding: '8px 16px 12px' }}>
        <div style={{ font: `600 11px/14px ${Os.font.text}`, color: Os.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase', marginBottom: 10 }}>Pertanyaan populer</div>
        <div style={{ background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.lg, overflow: 'hidden' }}>
          {[
            'Cara membatalkan pesanan?',
            'Refund tidak masuk, bagaimana?',
            'Voucher tidak bisa dipakai',
            'Driver tidak datang',
            'Cara ubah alamat saat sedang pesan',
          ].map((q, i) => (
            <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 10, padding: 14, borderTop: i === 0 ? 'none' : `1px solid ${Os.color.border}`, cursor: 'pointer' }}>
              <div style={{ flex: 1, font: `500 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>{q}</div>
              <Icon name="chevron" size={14} color={Os.color.inkLo}/>
            </div>
          ))}
        </div>
      </div>
      <div style={{ padding: '8px 16px 32px' }}>
        <MButton variant="secondary" size="lg" full leading={<Icon name="chat" size={18}/>}>Chat dengan tim Mapalus</MButton>
      </div>
    </PhoneScreen>
  );
}

// ───────── PROFIL — PENGATURAN ─────────
function ScrSettings() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Pengaturan" leading="back"/></div>
      {[
        { title: 'Aplikasi', items: [
          { icon: 'info', label: 'Bahasa', detail: 'Indonesia' },
          { icon: 'pin', label: 'Wilayah', detail: 'Manado, Sulut' },
          { icon: 'bell', label: 'Notifikasi', detail: 'Lihat pengaturan' },
        ]},
        { title: 'Keamanan', items: [
          { icon: 'user', label: 'Ubah PIN', detail: '6 digit' },
          { icon: 'phone', label: 'Verifikasi 2 langkah', detail: 'Aktif via SMS' },
          { icon: 'settings', label: 'Sesi & perangkat', detail: '2 perangkat aktif' },
        ]},
        { title: 'Tentang', items: [
          { icon: 'info', label: 'Syarat & ketentuan' },
          { icon: 'info', label: 'Kebijakan privasi' },
          { icon: 'info', label: 'Versi aplikasi', detail: 'v1.0.3 (build 482)' },
        ]},
      ].map((sec, sx) => (
        <div key={sx} style={{ padding: '0 16px 12px' }}>
          <div style={{ font: `600 11px/14px ${Os.font.text}`, color: Os.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase', padding: '4px 4px 8px' }}>{sec.title}</div>
          <div style={{ background: Os.color.surface, border: `1px solid ${Os.color.border}`, borderRadius: Os.radius.lg, overflow: 'hidden' }}>
            {sec.items.map((it, i) => (
              <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 14, borderTop: i === 0 ? 'none' : `1px solid ${Os.color.border}`, cursor: 'pointer' }}>
                <div style={{ width: 32, height: 32, borderRadius: 8, background: Os.color.surfaceAlt, color: Os.color.brand, display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name={it.icon} size={16}/></div>
                <div style={{ flex: 1 }}>
                  <div style={{ font: `500 13px/18px ${Os.font.text}`, color: Os.color.inkHi }}>{it.label}</div>
                  {it.detail && <div style={{ font: `400 11px/14px ${Os.font.text}`, color: Os.color.inkLo, marginTop: 2 }}>{it.detail}</div>}
                </div>
                <Icon name="chevron" size={14} color={Os.color.inkLo}/>
              </div>
            ))}
          </div>
        </div>
      ))}
      <div style={{ padding: '8px 16px 32px' }}>
        <MButton variant="tertiary" size="md" full>Keluar dari akun</MButton>
      </div>
    </PhoneScreen>
  );
}

Object.assign(window, {
  ScrOrderDetail, ScrOrderRate, ScrOrderHelp, ScrOrderCancelled,
  ScrProfileEdit, ScrSavedAddresses, ScrPaymentMethods, ScrVouchers,
  ScrNotifPrefs, ScrHelp, ScrSettings,
});
