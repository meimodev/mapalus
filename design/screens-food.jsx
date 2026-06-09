// Mapalus — Food / Groceries / Cart screens

const Fs = window.MapalusTokens;

// ───────── MERCHANT LIST (Food category) ─────────
function ScrFoodList() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Makanan" leading="back" trailing={
        <button style={{ width: 40, height: 40, borderRadius: '50%', background: Fs.color.surface, border: `1px solid ${Fs.color.border}`, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Fs.color.inkHi, cursor: 'pointer' }}>
          <Icon name="search" size={18}/>
        </button>
      }/></div>
      <div style={{ padding: '0 16px 12px', display: 'flex', gap: 8, overflowX: 'auto' }}>
        {['Semua', 'Khas Manado', 'Seafood', 'Bakso', 'Kopi', 'Cepat saji'].map((c, i) => (
          <MChip key={c} active={i === 1}>{c}</MChip>
        ))}
      </div>
      <div style={{ padding: '0 16px 16px', display: 'flex', flexDirection: 'column', gap: 12 }}>
        {[
          { name: 'Warung Tinutuan Megamas', kategori: 'Khas Manado', rating: '4.8', eta: '20 mnt', distance: '1.2 km' },
          { name: 'RM Wakeke Ibu Lin', kategori: 'Khas Manado · Seafood', rating: '4.9', eta: '25 mnt', distance: '2.4 km' },
          { name: 'Tinutuan Mama Maya', kategori: 'Khas Manado', rating: '4.7', eta: '18 mnt', distance: '0.9 km' },
          { name: 'Bubur Kawanua', kategori: 'Khas Manado', rating: '4.6', eta: '22 mnt', distance: '1.7 km' },
        ].map((m, i) => <MerchantCard key={i} {...m}/>)}
      </div>
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0 }}><MTabBar active="search"/></div>
    </PhoneScreen>
  );
}

// ───────── MERCHANT DETAIL ─────────
function ScrMerchantDetail() {
  return (
    <PhoneScreen>
      {/* Hero image */}
      <div style={{ position: 'relative' }}>
        <ImgStripe h={200} label="hero merchant photo"/>
        <button style={{
          position: 'absolute', top: 12, left: 12,
          width: 40, height: 40, borderRadius: '50%',
          background: 'rgba(26,27,31,0.7)', backdropFilter: 'blur(8px)',
          border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center',
          color: Fs.color.inkHi, cursor: 'pointer',
        }}><Icon name="chevronLeft" size={18}/></button>
      </div>
      {/* Merchant header */}
      <div style={{ padding: 16, borderBottom: `1px solid ${Fs.color.border}` }}>
        <div style={{ font: `600 11px/14px ${Fs.font.text}`, color: Fs.color.brand, letterSpacing: 0.6, textTransform: 'uppercase' }}>Khas Manado</div>
        <div style={{ font: `300 24px/28px ${Fs.font.display}`, color: Fs.color.inkHi, marginTop: 6, letterSpacing: -0.6 }}>Warung Tinutuan Megamas</div>
        <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginTop: 10, font: `500 12px/16px ${Fs.font.text}`, color: Fs.color.ink }}>
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}><Icon name="star" size={14} color={Fs.color.brand}/> 4.8 (1.2rb)</span>
          <span style={{ color: Fs.color.borderStrong }}>·</span>
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}><Icon name="clock" size={14} color={Fs.color.inkLo}/> 20 mnt</span>
          <span style={{ color: Fs.color.borderStrong }}>·</span>
          <span style={{ color: Fs.color.inkLo }}>1.2 km</span>
        </div>
      </div>
      {/* Category pills */}
      <div style={{ padding: '12px 16px', display: 'flex', gap: 8, overflowX: 'auto', borderBottom: `1px solid ${Fs.color.border}` }}>
        {['Populer', 'Tinutuan', 'Cakalang', 'Minuman', 'Sambal'].map((c, i) => (
          <MChip key={c} active={i === 0}>{c}</MChip>
        ))}
      </div>
      {/* Menu */}
      <div style={{ padding: '16px 16px 100px' }}>
        <div style={{ font: `700 15px/20px ${Fs.font.text}`, color: Fs.color.inkHi, marginBottom: 12 }}>Populer</div>
        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
          <ProductCard name="Tinutuan Komplit + Cakalang Fufu" harga={32000} qty={1} onAdd={()=>{}} onSub={()=>{}}/>
          <ProductCard name="Bubur Manado spesial pedas" harga={28000} qty={0} onAdd={()=>{}} onSub={()=>{}}/>
          <ProductCard name="Cakalang Fufu Suwir" harga={45000} qty={0} onAdd={()=>{}} onSub={()=>{}}/>
          <ProductCard name="Es Kelapa Muda Selasih" harga={18000} qty={2} onAdd={()=>{}} onSub={()=>{}}/>
        </div>
      </div>
      {/* Floating cart */}
      <div style={{ position: 'absolute', left: 16, right: 16, bottom: 16 }}>
        <MCartBar count={3} total={87000}/>
      </div>
    </PhoneScreen>
  );
}

// ───────── CART ─────────
function ScrCart() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Keranjang" leading="back"/></div>
      {/* Merchant block */}
      <div style={{ margin: '0 16px', padding: 14, background: Fs.color.surface, border: `1px solid ${Fs.color.border}`, borderRadius: Fs.radius.lg, display: 'flex', alignItems: 'center', gap: 10 }}>
        <Icon name="cutlery" size={18} color={Fs.color.brand}/>
        <div style={{ flex: 1 }}>
          <div style={{ font: `600 14px/18px ${Fs.font.text}`, color: Fs.color.inkHi }}>Warung Tinutuan Megamas</div>
          <div style={{ font: `400 12px/16px ${Fs.font.text}`, color: Fs.color.inkLo }}>Estimasi tiba 13:10</div>
        </div>
      </div>
      {/* Items */}
      <div style={{ padding: '16px 16px 0' }}>
        {[
          { name: 'Tinutuan Komplit + Cakalang Fufu', qty: 1, harga: 32000 },
          { name: 'Es Kelapa Muda Selasih', qty: 2, harga: 18000 },
          { name: 'Sambal Roa', qty: 1, harga: 19000 },
        ].map((it, i) => (
          <div key={i} style={{ display: 'flex', gap: 12, padding: '12px 0', borderTop: i === 0 ? 'none' : `1px solid ${Fs.color.border}` }}>
            <ImgStripe h={60} style={{ width: 60, borderRadius: 10 }}/>
            <div style={{ flex: 1 }}>
              <div style={{ font: `500 13px/18px ${Fs.font.text}`, color: Fs.color.inkHi }}>{it.name}</div>
              <div style={{ font: `700 13px/18px ${Fs.font.text}`, color: Fs.color.inkHi, marginTop: 4 }}>Rp {(it.harga * it.qty).toLocaleString('id-ID')}</div>
            </div>
            <div style={{ display: 'flex', alignItems: 'center', gap: 6, alignSelf: 'flex-end', background: Fs.color.brandSoft, borderRadius: 999, padding: 2 }}>
              <button style={{ width: 26, height: 26, borderRadius: '50%', background: 'transparent', color: Fs.color.brand, border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name="minus" size={14}/></button>
              <span style={{ font: `700 12px/16px ${Fs.font.text}`, color: Fs.color.brand, minWidth: 14, textAlign: 'center' }}>{it.qty}</span>
              <button style={{ width: 26, height: 26, borderRadius: '50%', background: Fs.color.brand, color: Fs.color.onBrand, border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name="plus" size={14}/></button>
            </div>
          </div>
        ))}
      </div>
      {/* Note */}
      <div style={{ padding: '8px 16px 16px' }}>
        <MField label="Catatan untuk merchant" placeholder="Contoh: pedas sedang, tanpa daun bawang"/>
      </div>
      {/* Summary */}
      <div style={{ margin: '0 16px 16px', padding: 16, background: Fs.color.surface, border: `1px solid ${Fs.color.border}`, borderRadius: Fs.radius.lg }}>
        {[
          { l: 'Subtotal', v: 'Rp 87.000' },
          { l: 'Biaya pengiriman', v: 'Rp 8.000' },
          { l: 'Biaya layanan', v: 'Rp 2.000' },
        ].map((r, i) => (
          <div key={i} style={{ display: 'flex', justifyContent: 'space-between', padding: '6px 0', font: `400 13px/18px ${Fs.font.text}`, color: Fs.color.ink }}>
            <span>{r.l}</span><span>{r.v}</span>
          </div>
        ))}
        <div style={{ height: 1, background: Fs.color.border, margin: '8px 0' }}/>
        <div style={{ display: 'flex', justifyContent: 'space-between', font: `700 15px/20px ${Fs.font.text}`, color: Fs.color.inkHi }}>
          <span>Total</span><span>Rp 97.000</span>
        </div>
      </div>
      {/* CTA */}
      <div style={{ position: 'absolute', left: 16, right: 16, bottom: 16 }}>
        <MButton variant="primary" size="lg" full trailing={<Icon name="arrowRight" size={18} strokeWidth={2.4}/>}>Lanjutkan ke checkout</MButton>
      </div>
    </PhoneScreen>
  );
}

// ───────── CHECKOUT MAP PINPOINT ─────────
function ScrCheckoutMap() {
  return (
    <PhoneScreen statusBar={false}>
      {/* Map */}
      <div style={{ height: 380, position: 'relative', background: Fs.color.surface, overflow: 'hidden' }}>
        {/* Faux map pattern */}
        <svg width="100%" height="100%" viewBox="0 0 360 380" preserveAspectRatio="none" style={{ position: 'absolute', inset: 0 }}>
          <defs>
            <pattern id="grid" width="40" height="40" patternUnits="userSpaceOnUse">
              <path d="M40 0L0 0L0 40" stroke={Fs.color.border} strokeWidth="1" fill="none"/>
            </pattern>
          </defs>
          <rect width="100%" height="100%" fill={Fs.color.surface}/>
          <rect width="100%" height="100%" fill="url(#grid)"/>
          <path d="M-20 220 Q 100 180, 180 220 T 380 200" stroke={Fs.color.brand} strokeWidth="3" fill="none" opacity="0.6"/>
          <path d="M40 -20 Q 80 100, 60 200 T 100 400" stroke={Fs.color.borderStrong} strokeWidth="2" fill="none"/>
          <path d="M260 -20 Q 230 100, 280 220 T 240 400" stroke={Fs.color.borderStrong} strokeWidth="2" fill="none"/>
        </svg>
        <PhoneStatusBar/>
        {/* Back button */}
        <button style={{ position: 'absolute', top: 56, left: 16, width: 40, height: 40, borderRadius: '50%', background: Fs.color.surface, border: `1px solid ${Fs.color.border}`, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Fs.color.inkHi, cursor: 'pointer', boxShadow: Fs.elevation.md }}>
          <Icon name="chevronLeft" size={18}/>
        </button>
        {/* Centered pin */}
        <div style={{ position: 'absolute', top: '50%', left: '50%', transform: 'translate(-50%, -100%)' }}>
          <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center' }}>
            <div style={{ padding: '6px 12px', background: Fs.color.surfaceHi, color: Fs.color.inkHi, borderRadius: 999, font: `600 11px/14px ${Fs.font.text}`, marginBottom: 6, boxShadow: Fs.elevation.sm, whiteSpace: 'nowrap' }}>
              Geser peta untuk presisi
            </div>
            <Icon name="pin" size={36} color={Fs.color.brand} strokeWidth={2}/>
          </div>
        </div>
        {/* Recenter */}
        <button style={{ position: 'absolute', bottom: 16, right: 16, width: 44, height: 44, borderRadius: '50%', background: Fs.color.surface, border: `1px solid ${Fs.color.border}`, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Fs.color.brand, cursor: 'pointer', boxShadow: Fs.elevation.md }}>
          <Icon name="map" size={20}/>
        </button>
      </div>
      {/* Address sheet */}
      <div style={{ flex: 1, background: Fs.color.surface, borderTopLeftRadius: 24, borderTopRightRadius: 24, marginTop: -16, paddingTop: 8, position: 'relative', zIndex: 2 }}>
        <div style={{ width: 36, height: 4, background: Fs.color.borderStrong, borderRadius: 2, margin: '6px auto 14px' }}/>
        <div style={{ padding: '0 20px 20px' }}>
          <div style={{ font: `600 11px/14px ${Fs.font.text}`, color: Fs.color.brand, letterSpacing: 0.6, textTransform: 'uppercase', marginBottom: 4 }}>Alamat pengiriman</div>
          <div style={{ font: `600 16px/22px ${Fs.font.text}`, color: Fs.color.inkHi }}>Jl. Piere Tendean, Megamas</div>
          <div style={{ font: `400 12px/16px ${Fs.font.text}`, color: Fs.color.inkLo, marginTop: 4 }}>Manado, Sulawesi Utara 95111</div>
          <div style={{ marginTop: 16 }}>
            <MField label="Patokan / detail tambahan" placeholder="Contoh: depan minimarket, lantai 2" hint="Bantu kurir menemukan kamu lebih cepat"/>
          </div>
        </div>
        <div style={{ padding: '0 16px 16px' }}>
          <MButton variant="primary" size="lg" full>Konfirmasi alamat</MButton>
        </div>
      </div>
    </PhoneScreen>
  );
}

// ───────── PAYMENT METHOD ─────────
function ScrPayment() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Ringkasan & pembayaran" leading="back"/></div>
      {/* Address */}
      <div style={{ margin: '0 16px 12px', padding: 14, background: Fs.color.surface, border: `1px solid ${Fs.color.border}`, borderRadius: Fs.radius.lg }}>
        <div style={{ display: 'flex', alignItems: 'flex-start', gap: 10 }}>
          <div style={{ width: 32, height: 32, borderRadius: 8, background: Fs.color.brandSoft, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Fs.color.brand, flexShrink: 0 }}>
            <Icon name="pin" size={16}/>
          </div>
          <div style={{ flex: 1 }}>
            <div style={{ font: `600 13px/18px ${Fs.font.text}`, color: Fs.color.inkHi }}>Jl. Piere Tendean, Megamas</div>
            <div style={{ font: `400 12px/16px ${Fs.font.text}`, color: Fs.color.inkLo, marginTop: 2 }}>Depan minimarket, lt. 2</div>
          </div>
          <span style={{ font: `600 12px/16px ${Fs.font.text}`, color: Fs.color.brand, cursor: 'pointer' }}>Ubah</span>
        </div>
      </div>
      {/* Payment options */}
      <div style={{ padding: '4px 16px 0' }}>
        <div style={{ font: `700 13px/18px ${Fs.font.text}`, color: Fs.color.inkHi, margin: '8px 0 10px' }}>Metode pembayaran</div>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
          {[
            { icon: 'qris', label: 'QRIS', detail: 'Scan dari aplikasi pembayaran', selected: true },
            { icon: 'cash', label: 'Tunai', detail: 'Bayar saat pesanan tiba' },
            { icon: 'wallet', label: 'OVO', detail: 'Saldo Rp 245.000' },
            { icon: 'wallet', label: 'DANA', detail: 'Saldo Rp 88.500' },
          ].map((p, i) => (
            <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 14, background: p.selected ? Fs.color.brandSoft : Fs.color.surface, border: `1px solid ${p.selected ? Fs.color.brand : Fs.color.border}`, borderRadius: Fs.radius.md, cursor: 'pointer' }}>
              <div style={{ width: 36, height: 36, borderRadius: 10, background: p.selected ? Fs.color.brand : Fs.color.surfaceAlt, color: p.selected ? Fs.color.onBrand : Fs.color.inkHi, display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name={p.icon} size={18}/></div>
              <div style={{ flex: 1 }}>
                <div style={{ font: `600 14px/18px ${Fs.font.text}`, color: Fs.color.inkHi }}>{p.label}</div>
                <div style={{ font: `400 12px/16px ${Fs.font.text}`, color: Fs.color.inkLo }}>{p.detail}</div>
              </div>
              <div style={{ width: 20, height: 20, borderRadius: '50%', border: `2px solid ${p.selected ? Fs.color.brand : Fs.color.borderStrong}`, background: p.selected ? Fs.color.brand : 'transparent', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                {p.selected && <div style={{ width: 6, height: 6, background: Fs.color.onBrand, borderRadius: '50%' }}/>}
              </div>
            </div>
          ))}
        </div>
      </div>
      {/* Bottom CTA with summary */}
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, padding: 16, background: Fs.color.surface, borderTop: `1px solid ${Fs.color.border}` }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 10 }}>
          <div>
            <div style={{ font: `400 11px/14px ${Fs.font.text}`, color: Fs.color.inkLo }}>Total bayar</div>
            <div style={{ font: `700 18px/22px ${Fs.font.text}`, color: Fs.color.inkHi }}>Rp 97.000</div>
          </div>
          <MButton variant="primary" size="lg">Bayar sekarang</MButton>
        </div>
      </div>
    </PhoneScreen>
  );
}

Object.assign(window, { ScrFoodList, ScrMerchantDetail, ScrCart, ScrCheckoutMap, ScrPayment });
