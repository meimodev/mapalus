// Mapalus — New screens: product detail, delivery toggle, voucher, partner mode switch

const Ns = window.MapalusTokens;

// ───────── PRODUCT DETAIL (Consumer) ─────────
function ScrProductDetail() {
  const [qty, setQty] = React.useState(1);
  return (
    <PhoneScreen statusBar={false}>
      {/* Hero */}
      <div style={{ position: 'relative' }}>
        <ImgStripe h={300} label="foto produk"/>
        <PhoneStatusBar/>
        <button style={{ position: 'absolute', top: 56, left: 16, width: 40, height: 40, borderRadius: '50%', background: 'rgba(26,27,31,0.7)', backdropFilter: 'blur(8px)', border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center', color: Ns.color.inkHi, cursor: 'pointer' }}>
          <Icon name="chevronLeft" size={18}/>
        </button>
        <button style={{ position: 'absolute', top: 56, right: 16, width: 40, height: 40, borderRadius: '50%', background: 'rgba(26,27,31,0.7)', backdropFilter: 'blur(8px)', border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center', color: Ns.color.inkHi, cursor: 'pointer' }}>
          <Icon name="heart" size={18}/>
        </button>
      </div>

      {/* Body */}
      <div style={{ padding: '20px 20px 120px' }}>
        <div style={{ font: `600 11px/14px ${Ns.font.text}`, color: Ns.color.brand, letterSpacing: 0.6, textTransform: 'uppercase' }}>Khas Manado</div>
        <div style={{ font: `300 26px/30px ${Ns.font.display}`, color: Ns.color.inkHi, marginTop: 6, letterSpacing: -0.6 }}>
          Tinutuan Komplit + Cakalang Fufu
        </div>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginTop: 10, font: `500 12px/16px ${Ns.font.text}`, color: Ns.color.ink }}>
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}><Icon name="star" size={14} color={Ns.color.brand}/> 4.8 · 320 ulasan</span>
          <span style={{ color: Ns.color.borderStrong }}>·</span>
          <span>Warung Tinutuan Megamas</span>
        </div>
        <div style={{ font: `700 22px/26px ${Ns.font.text}`, color: Ns.color.inkHi, marginTop: 16, letterSpacing: -0.4 }}>
          Rp 32.000
        </div>

        <div style={{ font: `400 14px/22px ${Ns.font.text}`, color: Ns.color.ink, marginTop: 16, textWrap: 'pretty' }}>
          Bubur khas Manado dengan sayur kangkung, jagung pipil, labu kuning, dan kemangi segar — disajikan dengan suwiran cakalang fufu asap dan sambal roa.
        </div>

        {/* Variants */}
        <div style={{ marginTop: 24 }}>
          <div style={{ font: `700 13px/18px ${Ns.font.text}`, color: Ns.color.inkHi, marginBottom: 10 }}>Pilih ukuran</div>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
            {[
              { l: 'Reguler', s: '350 ml', p: 'Rp 32.000', sel: true },
              { l: 'Jumbo', s: '500 ml', p: '+ Rp 8.000' },
            ].map((v, i) => (
              <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 14, background: v.sel ? Ns.color.brandSoft : Ns.color.surface, border: `1px solid ${v.sel ? Ns.color.brand : Ns.color.border}`, borderRadius: Ns.radius.md }}>
                <div style={{ width: 20, height: 20, borderRadius: '50%', border: `2px solid ${v.sel ? Ns.color.brand : Ns.color.borderStrong}`, background: v.sel ? Ns.color.brand : 'transparent', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
                  {v.sel && <div style={{ width: 6, height: 6, background: Ns.color.onBrand, borderRadius: '50%' }}/>}
                </div>
                <div style={{ flex: 1 }}>
                  <div style={{ font: `600 14px/18px ${Ns.font.text}`, color: Ns.color.inkHi }}>{v.l}</div>
                  <div style={{ font: `400 11px/14px ${Ns.font.text}`, color: Ns.color.inkLo, marginTop: 2 }}>{v.s}</div>
                </div>
                <div style={{ font: `600 13px/18px ${Ns.font.text}`, color: Ns.color.inkHi }}>{v.p}</div>
              </div>
            ))}
          </div>
        </div>

        {/* Add-ons */}
        <div style={{ marginTop: 20 }}>
          <div style={{ font: `700 13px/18px ${Ns.font.text}`, color: Ns.color.inkHi, marginBottom: 10 }}>
            Tambahan <span style={{ color: Ns.color.inkLo, fontWeight: 400 }}>· opsional</span>
          </div>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
            {[
              { l: 'Sambal roa ekstra', p: '+ Rp 8.000', sel: true },
              { l: 'Telur asin', p: '+ Rp 5.000' },
              { l: 'Kerupuk udang', p: '+ Rp 3.000' },
            ].map((a, i) => (
              <label key={i} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '10px 14px', background: Ns.color.surface, border: `1px solid ${Ns.color.border}`, borderRadius: Ns.radius.md, cursor: 'pointer' }}>
                <div style={{ width: 18, height: 18, borderRadius: 5, border: `2px solid ${a.sel ? Ns.color.brand : Ns.color.borderStrong}`, background: a.sel ? Ns.color.brand : 'transparent', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
                  {a.sel && <Icon name="check" size={10} color={Ns.color.onBrand} strokeWidth={3}/>}
                </div>
                <div style={{ flex: 1, font: `500 14px/18px ${Ns.font.text}`, color: Ns.color.inkHi }}>{a.l}</div>
                <div style={{ font: `500 12px/16px ${Ns.font.text}`, color: Ns.color.inkLo }}>{a.p}</div>
              </label>
            ))}
          </div>
        </div>

        {/* Notes */}
        <div style={{ marginTop: 20 }}>
          <MField label="Catatan" placeholder="Pedas sedang, tanpa daun bawang"/>
        </div>
      </div>

      {/* Sticky bottom bar — qty + add */}
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, padding: 16, background: Ns.color.canvas, borderTop: `1px solid ${Ns.color.border}` }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 6, padding: 4, border: `1px solid ${Ns.color.border}`, borderRadius: 999 }}>
            <button onClick={() => setQty(Math.max(1, qty - 1))} style={{ width: 32, height: 32, borderRadius: '50%', background: 'transparent', color: Ns.color.inkHi, border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer' }}><Icon name="minus" size={16}/></button>
            <span style={{ font: `700 14px/18px ${Ns.font.text}`, color: Ns.color.inkHi, minWidth: 18, textAlign: 'center' }}>{qty}</span>
            <button onClick={() => setQty(qty + 1)} style={{ width: 32, height: 32, borderRadius: '50%', background: Ns.color.brand, color: Ns.color.onBrand, border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer' }}><Icon name="plus" size={16}/></button>
          </div>
          <MButton variant="primary" size="lg" full>Tambah · Rp {(40000 * qty).toLocaleString('id-ID')}</MButton>
        </div>
      </div>
    </PhoneScreen>
  );
}

// ───────── PARTNER PRODUCT DETAIL (merchant edits item) ─────────
function ScrPartnerProduct() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Detail produk" leading="back" trailing={
        <button style={{ font: `600 13px/18px ${Ns.font.text}`, color: Ns.color.brand, background: 'transparent', border: 'none', cursor: 'pointer' }}>Simpan</button>
      }/></div>
      <div style={{ padding: '0 16px 100px' }}>
        {/* Photo */}
        <div style={{ position: 'relative', borderRadius: Ns.radius.lg, overflow: 'hidden', marginBottom: 16 }}>
          <ImgStripe h={180} label="foto produk"/>
          <button style={{ position: 'absolute', bottom: 12, right: 12, padding: '8px 12px', background: 'rgba(26,27,31,0.85)', backdropFilter: 'blur(8px)', border: `1px solid ${Ns.color.border}`, borderRadius: 999, color: Ns.color.inkHi, font: `600 12px/16px ${Ns.font.text}`, display: 'flex', alignItems: 'center', gap: 6, cursor: 'pointer' }}>
            <Icon name="camera" size={14}/> Ganti foto
          </button>
        </div>

        {/* Availability toggle */}
        <div style={{ padding: 14, background: Ns.color.surface, border: `1px solid ${Ns.color.border}`, borderRadius: Ns.radius.md, display: 'flex', alignItems: 'center', gap: 12, marginBottom: 16 }}>
          <div style={{ width: 8, height: 8, borderRadius: '50%', background: Ns.color.success, boxShadow: `0 0 0 3px ${Ns.color.successSoft}` }}/>
          <div style={{ flex: 1 }}>
            <div style={{ font: `600 14px/18px ${Ns.font.text}`, color: Ns.color.inkHi }}>Tersedia hari ini</div>
            <div style={{ font: `400 12px/16px ${Ns.font.text}`, color: Ns.color.inkLo, marginTop: 2 }}>Pelanggan bisa pesan menu ini</div>
          </div>
          {/* iOS-ish switch */}
          <div style={{ width: 44, height: 26, background: Ns.color.brand, borderRadius: 13, padding: 2, display: 'flex', justifyContent: 'flex-end' }}>
            <div style={{ width: 22, height: 22, borderRadius: '50%', background: Ns.color.onBrand }}/>
          </div>
        </div>

        {/* Form */}
        <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
          <MField label="Nama produk" placeholder="Tinutuan Komplit + Cakalang Fufu"/>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
            <MField label="Harga" placeholder="32.000" leading={<span style={{ font: `500 13px/16px ${Ns.font.text}`, color: Ns.color.inkLo, paddingRight: 6, borderRight: `1px solid ${Ns.color.border}`, marginRight: 6 }}>Rp</span>}/>
            <MField label="Kategori" placeholder="Khas Manado" trailing={<Icon name="chevron" size={14} color={Ns.color.inkLo}/>}/>
          </div>
          <MField label="Deskripsi" placeholder="Bubur Manado dengan suwiran cakalang fufu" multiline/>
        </div>

        {/* Stats */}
        <div style={{ marginTop: 24, padding: 14, background: Ns.color.surface, border: `1px solid ${Ns.color.border}`, borderRadius: Ns.radius.md }}>
          <div style={{ font: `600 11px/14px ${Ns.font.text}`, color: Ns.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase', marginBottom: 10 }}>Performa 30 hari</div>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 12 }}>
            <div>
              <div style={{ font: `700 18px/22px ${Ns.font.text}`, color: Ns.color.inkHi }}>248</div>
              <div style={{ font: `400 11px/14px ${Ns.font.text}`, color: Ns.color.inkLo, marginTop: 2 }}>Terjual</div>
            </div>
            <div>
              <div style={{ font: `700 18px/22px ${Ns.font.text}`, color: Ns.color.inkHi }}>4.9</div>
              <div style={{ font: `400 11px/14px ${Ns.font.text}`, color: Ns.color.inkLo, marginTop: 2 }}>Rating</div>
            </div>
            <div>
              <div style={{ font: `700 18px/22px ${Ns.font.text}`, color: Ns.color.inkHi }}>Rp 7,9jt</div>
              <div style={{ font: `400 11px/14px ${Ns.font.text}`, color: Ns.color.inkLo, marginTop: 2 }}>Pendapatan</div>
            </div>
          </div>
        </div>
      </div>
    </PhoneScreen>
  );
}

// ───────── CART with VOUCHER ─────────
function ScrCartVoucher() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Keranjang" leading="back"/></div>
      {/* Merchant block */}
      <div style={{ margin: '0 16px', padding: 14, background: Ns.color.surface, border: `1px solid ${Ns.color.border}`, borderRadius: Ns.radius.lg, display: 'flex', alignItems: 'center', gap: 10 }}>
        <Icon name="cutlery" size={18} color={Ns.color.brand}/>
        <div style={{ flex: 1 }}>
          <div style={{ font: `600 14px/18px ${Ns.font.text}`, color: Ns.color.inkHi }}>Warung Tinutuan Megamas</div>
          <div style={{ font: `400 12px/16px ${Ns.font.text}`, color: Ns.color.inkLo }}>Estimasi tiba 13:10</div>
        </div>
      </div>

      {/* Items (compact) */}
      <div style={{ padding: '12px 16px 0' }}>
        {[
          { name: 'Tinutuan Komplit', qty: 1, harga: 32000 },
          { name: 'Es Kelapa Muda', qty: 2, harga: 18000 },
        ].map((it, i) => (
          <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '10px 0', borderTop: i === 0 ? 'none' : `1px solid ${Ns.color.border}` }}>
            <div style={{ width: 32, height: 32, background: Ns.color.surfaceAlt, borderRadius: 8, display: 'flex', alignItems: 'center', justifyContent: 'center', font: `700 12px/14px ${Ns.font.text}`, color: Ns.color.brand }}>{it.qty}×</div>
            <div style={{ flex: 1, font: `500 13px/18px ${Ns.font.text}`, color: Ns.color.inkHi }}>{it.name}</div>
            <div style={{ font: `600 13px/18px ${Ns.font.text}`, color: Ns.color.inkHi }}>Rp {(it.harga * it.qty).toLocaleString('id-ID')}</div>
          </div>
        ))}
      </div>

      {/* Voucher row — applied state */}
      <div style={{ padding: '16px 16px 0' }}>
        <div style={{ font: `600 11px/14px ${Ns.font.text}`, color: Ns.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase', marginBottom: 8 }}>Voucher</div>
        <div style={{ padding: 12, background: Ns.color.brandSoft, border: `1px dashed ${Ns.color.brand}`, borderRadius: Ns.radius.md, display: 'flex', alignItems: 'center', gap: 12 }}>
          <div style={{ width: 36, height: 36, borderRadius: 10, background: Ns.color.brand, color: Ns.color.onBrand, display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
            <Icon name="ticket" size={18}/>
          </div>
          <div style={{ flex: 1 }}>
            <div style={{ font: `700 13px/18px ${Ns.font.text}`, color: Ns.color.inkHi, fontFamily: Ns.font.mono, letterSpacing: 0.6 }}>TINU30</div>
            <div style={{ font: `400 11px/14px ${Ns.font.text}`, color: Ns.color.ink, marginTop: 2 }}>Diskon 30% maks. Rp 15.000</div>
          </div>
          <button style={{ background: 'transparent', border: 'none', color: Ns.color.inkLo, cursor: 'pointer', font: `600 12px/16px ${Ns.font.text}` }}>Lepas</button>
        </div>
        <button style={{ width: '100%', marginTop: 8, padding: '12px 14px', background: Ns.color.surface, border: `1px solid ${Ns.color.border}`, borderRadius: Ns.radius.md, display: 'flex', alignItems: 'center', gap: 10, cursor: 'pointer', textAlign: 'left' }}>
          <Icon name="ticket" size={16} color={Ns.color.inkLo}/>
          <span style={{ flex: 1, font: `500 13px/18px ${Ns.font.text}`, color: Ns.color.ink }}>Ada voucher lain? Tambahkan kode</span>
          <Icon name="chevron" size={14} color={Ns.color.inkLo}/>
        </button>
      </div>

      {/* Summary */}
      <div style={{ margin: '20px 16px 0', padding: 14, background: Ns.color.surface, border: `1px solid ${Ns.color.border}`, borderRadius: Ns.radius.lg }}>
        {[
          { l: 'Subtotal', v: 'Rp 68.000' },
          { l: 'Biaya pengiriman', v: 'Rp 8.000' },
          { l: 'Biaya layanan', v: 'Rp 2.000' },
          { l: 'Diskon TINU30', v: '− Rp 15.000', accent: true },
        ].map((r, i) => (
          <div key={i} style={{ display: 'flex', justifyContent: 'space-between', padding: '5px 0', font: `400 13px/18px ${Ns.font.text}`, color: r.accent ? Ns.color.brand : Ns.color.ink }}>
            <span>{r.l}</span><span style={{ fontWeight: r.accent ? 700 : 400 }}>{r.v}</span>
          </div>
        ))}
        <div style={{ height: 1, background: Ns.color.border, margin: '8px 0' }}/>
        <div style={{ display: 'flex', justifyContent: 'space-between', font: `700 15px/20px ${Ns.font.text}`, color: Ns.color.inkHi }}>
          <span>Total</span><span>Rp 63.000</span>
        </div>
      </div>

      <div style={{ position: 'absolute', left: 16, right: 16, bottom: 16 }}>
        <MButton variant="primary" size="lg" full trailing={<Icon name="arrowRight" size={18} strokeWidth={2.4}/>}>Lanjut · Rp 63.000</MButton>
      </div>
    </PhoneScreen>
  );
}

// ───────── PAYMENT with delivery toggle ─────────
function ScrPaymentDelivery() {
  const [mode, setMode] = React.useState('now'); // 'now' | 'scheduled'
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Ringkasan & pembayaran" leading="back"/></div>

      {/* Delivery time toggle */}
      <div style={{ padding: '0 16px 12px' }}>
        <div style={{ font: `700 13px/18px ${Ns.font.text}`, color: Ns.color.inkHi, marginBottom: 10 }}>Waktu pengiriman</div>
        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8 }}>
          <button onClick={() => setMode('now')} style={{
            padding: 14,
            background: mode === 'now' ? Ns.color.brandSoft : Ns.color.surface,
            border: `1px solid ${mode === 'now' ? Ns.color.brand : Ns.color.border}`,
            borderRadius: Ns.radius.md,
            textAlign: 'left',
            cursor: 'pointer',
          }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 6 }}>
              <Icon name="bolt" size={16} color={mode === 'now' ? Ns.color.brand : Ns.color.inkHi}/>
              <span style={{ font: `700 13px/18px ${Ns.font.text}`, color: Ns.color.inkHi }}>Antar sekarang</span>
            </div>
            <div style={{ font: `400 11px/14px ${Ns.font.text}`, color: Ns.color.inkLo }}>Tiba ~25 mnt</div>
          </button>
          <button onClick={() => setMode('scheduled')} style={{
            padding: 14,
            background: mode === 'scheduled' ? Ns.color.brandSoft : Ns.color.surface,
            border: `1px solid ${mode === 'scheduled' ? Ns.color.brand : Ns.color.border}`,
            borderRadius: Ns.radius.md,
            textAlign: 'left',
            cursor: 'pointer',
          }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 6 }}>
              <Icon name="clock" size={16} color={mode === 'scheduled' ? Ns.color.brand : Ns.color.inkHi}/>
              <span style={{ font: `700 13px/18px ${Ns.font.text}`, color: Ns.color.inkHi }}>Antar nanti</span>
            </div>
            <div style={{ font: `400 11px/14px ${Ns.font.text}`, color: Ns.color.inkLo }}>Pilih dari 4 jadwal</div>
          </button>
        </div>

        {/* Scheduled — 4 fixed server-defined slots, shown directly */}
        {mode === 'scheduled' && (
          <div style={{ marginTop: 12, padding: 14, background: Ns.color.surface, border: `1px solid ${Ns.color.border}`, borderRadius: Ns.radius.md }}>
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 12 }}>
              <div style={{ font: `600 11px/14px ${Ns.font.text}`, color: Ns.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase' }}>Jadwal hari ini</div>
              <div style={{ font: `400 11px/14px ${Ns.font.text}`, color: Ns.color.inkLo }}>4 slot tersedia</div>
            </div>
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8 }}>
              {[
                { id: 'pagi',  label: 'Pagi',   range: '07:00 – 10:00', icon: '🌅', status: 'closed', note: 'Sudah lewat' },
                { id: 'siang', label: 'Siang',  range: '11:00 – 14:00', icon: '☀️', status: 'selected' },
                { id: 'sore',  label: 'Sore',   range: '15:00 – 18:00', icon: '🌇', status: 'open', note: 'Tersisa 12 slot' },
                { id: 'malam', label: 'Malam',  range: '19:00 – 22:00', icon: '🌙', status: 'open', note: 'Tersisa 24 slot' },
              ].map(s => {
                const isSel = s.status === 'selected';
                const isClosed = s.status === 'closed';
                return (
                  <div key={s.id} style={{
                    padding: 12,
                    background: isSel ? Ns.color.brandSoft : (isClosed ? 'transparent' : Ns.color.canvas),
                    border: `1.5px solid ${isSel ? Ns.color.brand : Ns.color.border}`,
                    borderRadius: Ns.radius.md,
                    opacity: isClosed ? 0.45 : 1,
                    cursor: isClosed ? 'not-allowed' : 'pointer',
                    position: 'relative',
                  }}>
                    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                      <span style={{ fontSize: 16 }}>{s.icon}</span>
                      {isSel && <div style={{ width: 16, height: 16, borderRadius: '50%', background: Ns.color.brand, display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name="check" size={10} color={Ns.color.onBrand} strokeWidth={3.5}/></div>}
                      {isClosed && <div style={{ font: `600 9px/12px ${Ns.font.text}`, color: Ns.color.inkLo, padding: '2px 6px', background: Ns.color.surfaceAlt, borderRadius: 999, letterSpacing: 0.4, textTransform: 'uppercase' }}>Tutup</div>}
                    </div>
                    <div style={{ font: `700 14px/18px ${Ns.font.text}`, color: Ns.color.inkHi, marginTop: 8 }}>{s.label}</div>
                    <div style={{ font: `500 11px/14px ${Ns.font.text}`, color: Ns.color.ink, fontFamily: Ns.font.mono, marginTop: 2 }}>{s.range}</div>
                    {s.note && <div style={{ font: `400 10px/14px ${Ns.font.text}`, color: isSel ? Ns.color.brand : Ns.color.inkLo, marginTop: 6 }}>{s.note}</div>}
                  </div>
                );
              })}
            </div>
            <div style={{ font: `400 11px/16px ${Ns.font.text}`, color: Ns.color.inkLo, marginTop: 12, display: 'flex', gap: 8 }}>
              <Icon name="info" size={12} color={Ns.color.inkLo}/>
              <span style={{ flex: 1 }}>Slot ditentukan sistem. Pesananmu disiapkan tepat sebelum slot dimulai.</span>
            </div>
          </div>
        )}
        {mode === 'now' && (
          <div style={{ marginTop: 12, padding: 12, background: Ns.color.surfaceAlt, borderRadius: 10, font: `400 12px/18px ${Ns.font.text}`, color: Ns.color.ink, display: 'flex', gap: 10 }}>
            <Icon name="info" size={14} color={Ns.color.brand}/>
            <span>Driver dicarikan saat kamu bayar. Estimasi tiba 13:10.</span>
          </div>
        )}
      </div>

      {/* Address (compact) */}
      <div style={{ margin: '4px 16px 12px', padding: 12, background: Ns.color.surface, border: `1px solid ${Ns.color.border}`, borderRadius: Ns.radius.md, display: 'flex', alignItems: 'center', gap: 10 }}>
        <Icon name="pin" size={16} color={Ns.color.brand}/>
        <div style={{ flex: 1 }}>
          <div style={{ font: `600 13px/16px ${Ns.font.text}`, color: Ns.color.inkHi }}>Jl. Piere Tendean, Megamas</div>
        </div>
        <span style={{ font: `600 12px/16px ${Ns.font.text}`, color: Ns.color.brand, cursor: 'pointer' }}>Ubah</span>
      </div>

      {/* Payment options */}
      <div style={{ padding: '4px 16px 0' }}>
        <div style={{ font: `700 13px/18px ${Ns.font.text}`, color: Ns.color.inkHi, margin: '4px 0 10px' }}>Metode pembayaran</div>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
          {[
            { icon: 'qris', label: 'QRIS', detail: 'Scan dari aplikasi pembayaran', selected: true },
            { icon: 'wallet', label: 'OVO', detail: 'Saldo Rp 245.000' },
            { icon: 'cash', label: 'Tunai', detail: 'Bayar saat pesanan tiba' },
          ].map((p, i) => (
            <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 12, background: p.selected ? Ns.color.brandSoft : Ns.color.surface, border: `1px solid ${p.selected ? Ns.color.brand : Ns.color.border}`, borderRadius: Ns.radius.md, cursor: 'pointer' }}>
              <div style={{ width: 32, height: 32, borderRadius: 8, background: p.selected ? Ns.color.brand : Ns.color.surfaceAlt, color: p.selected ? Ns.color.onBrand : Ns.color.inkHi, display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name={p.icon} size={16}/></div>
              <div style={{ flex: 1 }}>
                <div style={{ font: `600 13px/18px ${Ns.font.text}`, color: Ns.color.inkHi }}>{p.label}</div>
                <div style={{ font: `400 11px/14px ${Ns.font.text}`, color: Ns.color.inkLo }}>{p.detail}</div>
              </div>
              <div style={{ width: 18, height: 18, borderRadius: '50%', border: `2px solid ${p.selected ? Ns.color.brand : Ns.color.borderStrong}`, background: p.selected ? Ns.color.brand : 'transparent', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                {p.selected && <div style={{ width: 6, height: 6, background: Ns.color.onBrand, borderRadius: '50%' }}/>}
              </div>
            </div>
          ))}
        </div>
      </div>

      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, padding: 14, background: Ns.color.surface, borderTop: `1px solid ${Ns.color.border}` }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <div>
            <div style={{ font: `400 11px/14px ${Ns.font.text}`, color: Ns.color.inkLo }}>Total bayar</div>
            <div style={{ font: `700 18px/22px ${Ns.font.text}`, color: Ns.color.inkHi }}>Rp 63.000</div>
          </div>
          <MButton variant="primary" size="lg">Bayar sekarang</MButton>
        </div>
      </div>
    </PhoneScreen>
  );
}

// ───────── PARTNER MODE SWITCHER (single-service login) ─────────
function ScrPartnerModeSwitch() {
  const services = [
    { id: 'food', icon: 'cutlery', title: 'Makanan / Minuman', sub: 'Warung Tinutuan Megamas', detail: 'Terima pesanan makanan & belanja sembako' },
    { id: 'laundry', icon: 'hanger', title: 'Laundry', sub: 'Laundry Kilat Tikala', detail: 'Terima pesanan cuci & jemput' },
  ];
  const [active, setActive] = React.useState('food');
  return (
    <PhoneScreen>
      <div style={{ padding: '20px 24px 8px' }}>
        <div style={{ font: `400 12px/16px ${Ns.font.text}`, color: Ns.color.inkLo }}>Halo, Pak Hen</div>
        <div style={{ font: `300 30px/34px ${Ns.font.display}`, color: Ns.color.inkHi, letterSpacing: -1, marginTop: 6 }}>
          Mode partner mana<br/>yang aktif hari ini?
        </div>
        <div style={{ font: `400 13px/20px ${Ns.font.text}`, color: Ns.color.inkLo, marginTop: 10, maxWidth: 280, textWrap: 'pretty' }}>
          Mapalus partner hanya bisa mengelola satu jenis layanan dalam sesi yang sama. Pilih dulu, baru bisa terima pesanan.
        </div>
      </div>

      <div style={{ padding: '24px 16px 0', display: 'flex', flexDirection: 'column', gap: 12 }}>
        {services.map(s => (
          <button key={s.id} onClick={() => setActive(s.id)} style={{
            textAlign: 'left',
            padding: 18,
            background: active === s.id ? Ns.color.brandSoft : Ns.color.surface,
            border: `1.5px solid ${active === s.id ? Ns.color.brand : Ns.color.border}`,
            borderRadius: Ns.radius.lg,
            display: 'flex', alignItems: 'flex-start', gap: 14,
            cursor: 'pointer',
            boxShadow: active === s.id ? `0 0 0 6px ${Ns.color.brandRing}` : 'none',
          }}>
            <div style={{
              width: 48, height: 48, borderRadius: 14,
              background: active === s.id ? Ns.color.brand : Ns.color.surfaceAlt,
              color: active === s.id ? Ns.color.onBrand : Ns.color.inkHi,
              display: 'flex', alignItems: 'center', justifyContent: 'center',
              flexShrink: 0,
            }}>
              <Icon name={s.icon} size={22}/>
            </div>
            <div style={{ flex: 1 }}>
              <div style={{ font: `700 16px/20px ${Ns.font.text}`, color: Ns.color.inkHi, letterSpacing: -0.2 }}>{s.title}</div>
              <div style={{ font: `500 12px/16px ${Ns.font.text}`, color: Ns.color.brand, marginTop: 4 }}>{s.sub}</div>
              <div style={{ font: `400 12px/18px ${Ns.font.text}`, color: Ns.color.inkLo, marginTop: 6, textWrap: 'pretty' }}>{s.detail}</div>
            </div>
            <div style={{ width: 22, height: 22, borderRadius: '50%', border: `2px solid ${active === s.id ? Ns.color.brand : Ns.color.borderStrong}`, background: active === s.id ? Ns.color.brand : 'transparent', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0, marginTop: 4 }}>
              {active === s.id && <Icon name="check" size={12} color={Ns.color.onBrand} strokeWidth={3}/>}
            </div>
          </button>
        ))}
      </div>

      <div style={{ padding: '20px 24px 0', font: `400 11px/16px ${Ns.font.text}`, color: Ns.color.inkLo, display: 'flex', gap: 8 }}>
        <Icon name="info" size={14} color={Ns.color.inkLo}/>
        <span style={{ flex: 1 }}>Mau ganti mode? Selesaikan dulu pesanan aktif, lalu kembali ke layar ini.</span>
      </div>

      <div style={{ position: 'absolute', left: 16, right: 16, bottom: 16 }}>
        <MButton variant="primary" size="lg" full>Mulai mode {active === 'food' ? 'Makanan' : 'Laundry'}</MButton>
      </div>
    </PhoneScreen>
  );
}

Object.assign(window, { ScrProductDetail, ScrPartnerProduct, ScrCartVoucher, ScrPaymentDelivery, ScrPartnerModeSwitch });
