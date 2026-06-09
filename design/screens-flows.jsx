// Mapalus — Inter-City + Laundry + Tracking + Profile + States

const Is = window.MapalusTokens;

// ───────── INTER-CITY ROUTE INPUT ─────────
function ScrIntercityRoute() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Antar Kota" leading="back"/></div>
      <div style={{ padding: '0 16px' }}>
        <div style={{ font: `300 24px/28px ${Is.font.display}`, color: Is.color.inkHi, letterSpacing: -0.6 }}>Mau ke mana?</div>
        <div style={{ font: `400 14px/20px ${Is.font.text}`, color: Is.color.inkLo, marginTop: 6 }}>Atur perjalanan antar kota di Sulawesi Utara.</div>
      </div>
      <div style={{ padding: '20px 16px', position: 'relative' }}>
        <div style={{ background: Is.color.surface, border: `1px solid ${Is.color.border}`, borderRadius: Is.radius.lg, padding: 8, position: 'relative' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 10 }}>
            <div style={{ width: 10, height: 10, borderRadius: '50%', background: Is.color.brand, boxShadow: `0 0 0 3px ${Is.color.brandRing}` }}/>
            <div style={{ flex: 1 }}>
              <div style={{ font: `400 11px/14px ${Is.font.text}`, color: Is.color.inkLo }}>Dari</div>
              <div style={{ font: `600 14px/18px ${Is.font.text}`, color: Is.color.inkHi }}>Megamas, Manado</div>
            </div>
          </div>
          <div style={{ height: 1, background: Is.color.border, margin: '0 14px' }}/>
          <div style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 10 }}>
            <div style={{ width: 10, height: 10, borderRadius: 2, background: Is.color.danger }}/>
            <div style={{ flex: 1 }}>
              <div style={{ font: `400 11px/14px ${Is.font.text}`, color: Is.color.inkLo }}>Ke</div>
              <div style={{ font: `600 14px/18px ${Is.font.text}`, color: Is.color.inkHi }}>Tomohon, Pasar Beriman</div>
            </div>
          </div>
        </div>
      </div>
      {/* Date & passengers */}
      <div style={{ padding: '0 16px', display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
        <div style={{ padding: 14, background: Is.color.surface, border: `1px solid ${Is.color.border}`, borderRadius: Is.radius.md }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, color: Is.color.brand }}>
            <Icon name="clock" size={16}/>
            <span style={{ font: `600 11px/14px ${Is.font.text}`, color: Is.color.inkLo, letterSpacing: 0.4, textTransform: 'uppercase' }}>Tanggal & jam</span>
          </div>
          <div style={{ font: `600 14px/18px ${Is.font.text}`, color: Is.color.inkHi, marginTop: 8 }}>Sab, 9 Mei</div>
          <div style={{ font: `400 12px/16px ${Is.font.text}`, color: Is.color.inkLo }}>08:00 WITA</div>
        </div>
        <div style={{ padding: 14, background: Is.color.surface, border: `1px solid ${Is.color.border}`, borderRadius: Is.radius.md }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, color: Is.color.brand }}>
            <Icon name="user" size={16}/>
            <span style={{ font: `600 11px/14px ${Is.font.text}`, color: Is.color.inkLo, letterSpacing: 0.4, textTransform: 'uppercase' }}>Penumpang</span>
          </div>
          <div style={{ font: `600 14px/18px ${Is.font.text}`, color: Is.color.inkHi, marginTop: 8 }}>2 orang</div>
          <div style={{ font: `400 12px/16px ${Is.font.text}`, color: Is.color.inkLo }}>Tanpa bagasi besar</div>
        </div>
      </div>
      {/* Vehicle list */}
      <div style={{ padding: 16 }}>
        <div style={{ font: `700 13px/18px ${Is.font.text}`, color: Is.color.inkHi, marginBottom: 10 }}>Pilih kendaraan</div>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
          {[
            { name: 'Standar', detail: 'Avanza · 4 penumpang', price: 85000, selected: false },
            { name: 'Premium', detail: 'Innova · AC dingin · Wi-Fi', price: 145000, selected: true },
            { name: 'Hemat (sharing)', detail: 'Patungan dgn penumpang lain', price: 55000, selected: false },
          ].map((v, i) => (
            <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 14, background: v.selected ? Is.color.brandSoft : Is.color.surface, border: `1px solid ${v.selected ? Is.color.brand : Is.color.border}`, borderRadius: Is.radius.md }}>
              <div style={{ width: 48, height: 36, borderRadius: 8, background: Is.color.surfaceAlt, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Is.color.inkHi }}><Icon name="car" size={22}/></div>
              <div style={{ flex: 1 }}>
                <div style={{ font: `600 14px/18px ${Is.font.text}`, color: Is.color.inkHi }}>{v.name}</div>
                <div style={{ font: `400 12px/16px ${Is.font.text}`, color: Is.color.inkLo }}>{v.detail}</div>
              </div>
              <div style={{ font: `700 14px/18px ${Is.font.text}`, color: Is.color.inkHi }}>Rp {v.price.toLocaleString('id-ID')}</div>
            </div>
          ))}
        </div>
      </div>
      <div style={{ position: 'absolute', left: 16, right: 16, bottom: 16 }}>
        <MButton variant="primary" size="lg" full>Booking untuk Sab, 9 Mei</MButton>
      </div>
    </PhoneScreen>
  );
}

// ───────── DATE/TIME PICKER SHEET ─────────
function ScrDatePicker() {
  return (
    <PhoneScreen bg="rgba(0,0,0,0.6)">
      <div style={{ flex: 1 }}/>
      <div style={{ background: Is.color.surface, borderTopLeftRadius: 24, borderTopRightRadius: 24, padding: '8px 0 16px', boxShadow: Is.elevation.lg }}>
        <div style={{ width: 36, height: 4, background: Is.color.borderStrong, borderRadius: 2, margin: '6px auto 14px' }}/>
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '0 20px 14px', borderBottom: `1px solid ${Is.color.border}` }}>
          <div style={{ font: `600 17px/22px ${Is.font.text}`, color: Is.color.inkHi }}>Pilih tanggal & jam</div>
          <button style={{ width: 32, height: 32, borderRadius: '50%', background: Is.color.surfaceAlt, border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center', color: Is.color.ink, cursor: 'pointer' }}><Icon name="x" size={16}/></button>
        </div>
        {/* Month nav */}
        <div style={{ padding: '14px 20px', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
          <button style={{ width: 32, height: 32, borderRadius: '50%', background: Is.color.surfaceAlt, border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center', color: Is.color.inkHi, cursor: 'pointer' }}><Icon name="chevronLeft" size={16}/></button>
          <div style={{ font: `600 14px/18px ${Is.font.text}`, color: Is.color.inkHi }}>Mei 2026</div>
          <button style={{ width: 32, height: 32, borderRadius: '50%', background: Is.color.surfaceAlt, border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center', color: Is.color.inkHi, cursor: 'pointer', transform: 'rotate(180deg)' }}><Icon name="chevronLeft" size={16}/></button>
        </div>
        {/* Calendar grid */}
        <div style={{ padding: '0 20px' }}>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(7, 1fr)', gap: 0, font: `600 11px/14px ${Is.font.text}`, color: Is.color.inkLo, padding: '4px 0' }}>
            {['Min','Sen','Sel','Rab','Kam','Jum','Sab'].map(d => <div key={d} style={{ textAlign: 'center' }}>{d}</div>)}
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(7, 1fr)', gap: 4, padding: '8px 0' }}>
            {Array.from({length: 35}).map((_, i) => {
              const d = i - 4;
              const isToday = d === 5;
              const isSelected = d === 9;
              const isPast = d < 5 || d > 0 && d < 5;
              const isOff = d <= 0 || d > 31;
              return (
                <div key={i} style={{
                  aspectRatio: '1', display: 'flex', alignItems: 'center', justifyContent: 'center',
                  borderRadius: '50%',
                  background: isSelected ? Is.color.brand : (isToday ? Is.color.brandSoft : 'transparent'),
                  color: isSelected ? Is.color.onBrand : (isOff ? Is.color.borderStrong : Is.color.inkHi),
                  font: `${isSelected ? 700 : 500} 13px/16px ${Is.font.text}`,
                }}>{isOff ? '' : d}</div>
              );
            })}
          </div>
        </div>
        {/* Time */}
        <div style={{ padding: '12px 20px 0' }}>
          <div style={{ font: `600 12px/16px ${Is.font.text}`, color: Is.color.inkLo, marginBottom: 8, letterSpacing: 0.4, textTransform: 'uppercase' }}>Jam keberangkatan</div>
          <div style={{ display: 'flex', gap: 8, overflowX: 'auto' }}>
            {['06:00','07:00','08:00','09:00','10:00','12:00'].map((t, i) => (
              <MChip key={t} active={i === 2}>{t}</MChip>
            ))}
          </div>
        </div>
        <div style={{ padding: '20px 16px 0' }}>
          <MButton variant="primary" size="lg" full>Konfirmasi · Sab, 9 Mei · 08:00</MButton>
        </div>
      </div>
    </PhoneScreen>
  );
}

// ───────── ORDER TRACKING ─────────
function ScrTracking() {
  return (
    <PhoneScreen statusBar={false}>
      {/* Map area */}
      <div style={{ height: 320, position: 'relative', background: Is.color.surface, overflow: 'hidden' }}>
        <svg width="100%" height="100%" viewBox="0 0 360 320" preserveAspectRatio="none" style={{ position: 'absolute', inset: 0 }}>
          <rect width="100%" height="100%" fill={Is.color.surface}/>
          <defs>
            <pattern id="g2" width="40" height="40" patternUnits="userSpaceOnUse">
              <path d="M40 0L0 0L0 40" stroke={Is.color.border} strokeWidth="1" fill="none"/>
            </pattern>
          </defs>
          <rect width="100%" height="100%" fill="url(#g2)"/>
          <path d="M40 260 Q 120 200, 180 180 T 320 80" stroke={Is.color.brand} strokeWidth="4" fill="none" strokeDasharray="0" strokeLinecap="round"/>
          <circle cx="40" cy="260" r="8" fill={Is.color.brand}/>
          <circle cx="320" cy="80" r="8" fill={Is.color.danger}/>
          <circle cx="180" cy="180" r="14" fill={Is.color.surface} stroke={Is.color.brand} strokeWidth="3"/>
          <circle cx="180" cy="180" r="6" fill={Is.color.brand}/>
        </svg>
        <PhoneStatusBar/>
        <button style={{ position: 'absolute', top: 56, left: 16, width: 40, height: 40, borderRadius: '50%', background: Is.color.surface, border: `1px solid ${Is.color.border}`, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Is.color.inkHi, cursor: 'pointer', boxShadow: Is.elevation.md }}>
          <Icon name="chevronLeft" size={18}/>
        </button>
      </div>
      {/* Sheet */}
      <div style={{ flex: 1, background: Is.color.surface, borderTopLeftRadius: 24, borderTopRightRadius: 24, marginTop: -16, padding: '8px 0 16px', position: 'relative', zIndex: 2 }}>
        <div style={{ width: 36, height: 4, background: Is.color.borderStrong, borderRadius: 2, margin: '6px auto 14px' }}/>
        <div style={{ padding: '0 20px' }}>
          <MBadge tone="info">Dalam perjalanan</MBadge>
          <div style={{ font: `300 22px/26px ${Is.font.display}`, color: Is.color.inkHi, marginTop: 10, letterSpacing: -0.4 }}>Kurir 8 menit lagi</div>
          <div style={{ font: `400 13px/18px ${Is.font.text}`, color: Is.color.inkLo, marginTop: 4 }}>Pesanan #MPL-29481 · Tinutuan Megamas</div>
        </div>
        {/* Driver card */}
        <div style={{ margin: '16px 16px 0', padding: 14, background: Is.color.canvas, border: `1px solid ${Is.color.border}`, borderRadius: Is.radius.lg, display: 'flex', alignItems: 'center', gap: 12 }}>
          <div style={{ width: 44, height: 44, borderRadius: '50%', background: Is.color.surfaceHi, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Is.color.inkHi, font: `600 16px/20px ${Is.font.text}` }}>RT</div>
          <div style={{ flex: 1 }}>
            <div style={{ font: `600 14px/18px ${Is.font.text}`, color: Is.color.inkHi }}>Roy Tampilang</div>
            <div style={{ font: `400 12px/16px ${Is.font.text}`, color: Is.color.inkLo, display: 'flex', alignItems: 'center', gap: 4, marginTop: 2 }}>
              <Icon name="star" size={12} color={Is.color.brand}/> 4.9 · DB 2841 KU · Vario hitam
            </div>
          </div>
          <button style={{ width: 36, height: 36, borderRadius: '50%', background: Is.color.surfaceAlt, border: `1px solid ${Is.color.border}`, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Is.color.inkHi }}><Icon name="chat" size={16}/></button>
          <button style={{ width: 36, height: 36, borderRadius: '50%', background: Is.color.brand, color: Is.color.onBrand, border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name="phone" size={16}/></button>
        </div>
        {/* Timeline */}
        <div style={{ padding: '20px 20px 0' }}>
          <MTimeline current={2} steps={[
            { title: 'Pesanan dikonfirmasi', detail: '12:34' },
            { title: 'Sedang disiapkan', detail: '12:38' },
            { title: 'Kurir menjemput', detail: 'Sekarang · 12:55' },
            { title: 'Pesanan tiba', detail: 'Diperkirakan 13:10' },
          ]}/>
        </div>
      </div>
    </PhoneScreen>
  );
}

// ───────── ORDERS HISTORY ─────────
function ScrOrders() {
  return (
    <PhoneScreen>
      <div style={{ padding: '4px 8px 8px' }}><MAppBar title="Pesanan" large leading="none"/></div>
      <div style={{ padding: '0 16px 12px', display: 'flex', gap: 8 }}>
        {['Aktif', 'Riwayat'].map((t, i) => (
          <button key={t} style={{
            flex: 1, padding: '10px 0',
            background: i === 0 ? Is.color.surface : 'transparent',
            border: `1px solid ${i === 0 ? Is.color.border : 'transparent'}`,
            borderRadius: Is.radius.md,
            font: `${i === 0 ? 700 : 500} 13px/18px ${Is.font.text}`,
            color: i === 0 ? Is.color.inkHi : Is.color.inkLo,
            cursor: 'pointer',
          }}>{t} {i === 0 && <span style={{ color: Is.color.brand }}>·2</span>}</button>
        ))}
      </div>
      <div style={{ padding: '0 16px 100px', display: 'flex', flexDirection: 'column', gap: 12 }}>
        <OrderCard status="Dalam perjalanan" merchant="Warung Tinutuan Megamas" items="3 item" total={97000} time="Hari ini, 12:34"/>
        <OrderCard status="Sedang diproses" merchant="Laundry Kilat Tikala" items="Cuci kering 4kg" total={45000} time="Hari ini, 09:12"/>
        <OrderCard status="Selesai" merchant="RM Wakeke Ibu Lin" items="2 item" total={128000} time="Kemarin"/>
        <OrderCard status="Dibatalkan" merchant="Toko Sembako Pak Hen" items="6 item" total={62000} time="3 Mei"/>
      </div>
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0 }}><MTabBar active="orders"/></div>
    </PhoneScreen>
  );
}

// ───────── PROFILE ─────────
function ScrProfile() {
  return (
    <PhoneScreen>
      <div style={{ padding: '4px 8px 8px' }}><MAppBar title="Profil" large leading="none"/></div>
      <div style={{ padding: '0 16px 16px' }}>
        <div style={{ padding: 16, background: Is.color.surface, border: `1px solid ${Is.color.border}`, borderRadius: Is.radius.lg, display: 'flex', alignItems: 'center', gap: 14 }}>
          <div style={{ width: 56, height: 56, borderRadius: '50%', background: `linear-gradient(135deg, ${Is.color.brand}, ${Is.color.brandLo})`, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Is.color.onBrand, font: `700 22px/28px ${Is.font.text}` }}>RP</div>
          <div style={{ flex: 1 }}>
            <div style={{ font: `600 16px/20px ${Is.font.text}`, color: Is.color.inkHi }}>Reza Pratama</div>
            <div style={{ font: `400 12px/16px ${Is.font.text}`, color: Is.color.inkLo, marginTop: 2 }}>+62 812 3456 7890</div>
          </div>
          <Icon name="chevron" size={18} color={Is.color.inkLo}/>
        </div>
      </div>
      {/* Sections */}
      {[
        { title: 'Akun', items: [
          { icon: 'pin', label: 'Alamat tersimpan', detail: '3 alamat' },
          { icon: 'wallet', label: 'Metode pembayaran', detail: 'OVO, DANA, QRIS' },
          { icon: 'bell', label: 'Notifikasi', detail: 'Aktif' },
        ]},
        { title: 'Bantuan', items: [
          { icon: 'chat', label: 'Pusat bantuan' },
          { icon: 'info', label: 'Syarat & kebijakan' },
          { icon: 'settings', label: 'Pengaturan aplikasi' },
        ]},
      ].map((sec, sx) => (
        <div key={sx} style={{ padding: '0 16px 16px' }}>
          <div style={{ font: `600 11px/14px ${Is.font.text}`, color: Is.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase', padding: '0 4px 8px' }}>{sec.title}</div>
          <div style={{ background: Is.color.surface, border: `1px solid ${Is.color.border}`, borderRadius: Is.radius.lg, overflow: 'hidden' }}>
            {sec.items.map((it, i) => (
              <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 14, borderTop: i === 0 ? 'none' : `1px solid ${Is.color.border}`, cursor: 'pointer' }}>
                <div style={{ width: 32, height: 32, borderRadius: 8, background: Is.color.surfaceAlt, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Is.color.brand }}><Icon name={it.icon} size={16}/></div>
                <div style={{ flex: 1 }}>
                  <div style={{ font: `500 14px/18px ${Is.font.text}`, color: Is.color.inkHi }}>{it.label}</div>
                  {it.detail && <div style={{ font: `400 12px/16px ${Is.font.text}`, color: Is.color.inkLo, marginTop: 2 }}>{it.detail}</div>}
                </div>
                <Icon name="chevron" size={16} color={Is.color.inkLo}/>
              </div>
            ))}
          </div>
        </div>
      ))}
      <div style={{ padding: '0 16px 100px' }}>
        <MButton variant="tertiary" size="md" full>Keluar</MButton>
      </div>
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0 }}><MTabBar active="profile"/></div>
    </PhoneScreen>
  );
}

// ───────── LAUNDRY ─────────
function ScrLaundry() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Laundry" leading="back"/></div>
      <div style={{ padding: '0 16px' }}>
        <div style={{ font: `300 24px/28px ${Is.font.display}`, color: Is.color.inkHi, letterSpacing: -0.6 }}>Pilih layanan</div>
        <div style={{ font: `400 13px/18px ${Is.font.text}`, color: Is.color.inkLo, marginTop: 4 }}>Estimasi berat dihitung saat penjemputan.</div>
      </div>
      <div style={{ padding: '20px 16px', display: 'flex', flexDirection: 'column', gap: 10 }}>
        {[
          { name: 'Cuci kering + setrika', price: '12.000/kg', detail: '2 hari · paling laris', selected: true },
          { name: 'Cuci kering saja', price: '8.000/kg', detail: '1 hari' },
          { name: 'Setrika saja', price: '6.000/kg', detail: '1 hari' },
          { name: 'Express (selesai hari ini)', price: '20.000/kg', detail: '6 jam' },
        ].map((l, i) => (
          <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 14, background: l.selected ? Is.color.brandSoft : Is.color.surface, border: `1px solid ${l.selected ? Is.color.brand : Is.color.border}`, borderRadius: Is.radius.md }}>
            <div style={{ width: 40, height: 40, borderRadius: 10, background: l.selected ? Is.color.brand : Is.color.surfaceAlt, color: l.selected ? Is.color.onBrand : Is.color.inkHi, display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name="hanger" size={18}/></div>
            <div style={{ flex: 1 }}>
              <div style={{ font: `600 14px/18px ${Is.font.text}`, color: Is.color.inkHi }}>{l.name}</div>
              <div style={{ font: `400 12px/16px ${Is.font.text}`, color: Is.color.inkLo }}>{l.detail}</div>
            </div>
            <div style={{ font: `700 13px/18px ${Is.font.text}`, color: Is.color.inkHi }}>Rp {l.price}</div>
          </div>
        ))}
      </div>
      <div style={{ padding: '0 16px' }}>
        <MField label="Estimasi berat" placeholder="Contoh: 4 kg" trailing={<span style={{ font: `500 13px/16px ${Is.font.text}`, color: Is.color.inkLo }}>kg</span>}/>
      </div>
      <div style={{ position: 'absolute', left: 16, right: 16, bottom: 16 }}>
        <MButton variant="primary" size="lg" full>Lanjut ke penjemputan</MButton>
      </div>
    </PhoneScreen>
  );
}

// ───────── EMPTY STATE ─────────
function ScrEmpty() {
  return (
    <PhoneScreen>
      <div style={{ padding: '4px 8px 8px' }}><MAppBar title="Pesanan" large leading="none"/></div>
      <div style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 24 }}>
        <MEmpty title="Belum ada pesanan" message="Yuk mulai pesan makanan, belanja, atau jadwalkan perjalanan kamu di Manado." action="Jelajahi layanan"/>
      </div>
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0 }}><MTabBar active="orders"/></div>
    </PhoneScreen>
  );
}

// ───────── LOADING / SKELETON ─────────
function ScrLoading() {
  return (
    <PhoneScreen>
      <div style={{ padding: '8px 16px 0' }}>
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '12px 0' }}>
          <div>
            <MSkeleton w={120} h={12} style={{ marginBottom: 6 }}/>
            <MSkeleton w={150} h={16}/>
          </div>
          <MSkeleton w={40} h={40} radius={20}/>
        </div>
        <MSkeleton h={44} radius={22}/>
      </div>
      <div style={{ padding: '20px 16px 0' }}>
        <MSkeleton h={120} radius={Is.radius.lg}/>
      </div>
      <div style={{ padding: '20px 16px 0', display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 8 }}>
        {[0,1,2,3].map(i => <MSkeleton key={i} h={84} radius={Is.radius.md}/>)}
      </div>
      <div style={{ padding: '24px 16px 0' }}>
        <MSkeleton w={140} h={18} style={{ marginBottom: 14 }}/>
        <MSkeleton h={180} radius={Is.radius.lg} style={{ marginBottom: 12 }}/>
        <MSkeleton h={180} radius={Is.radius.lg}/>
      </div>
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0 }}><MTabBar active="home"/></div>
    </PhoneScreen>
  );
}

// ───────── NO DRIVER STATE ─────────
function ScrNoDriver() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="" leading="back"/></div>
      <div style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', padding: '20px 32px', textAlign: 'center' }}>
        <div style={{ width: 96, height: 96, borderRadius: '50%', background: Is.color.warningSoft, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Is.color.warning, marginBottom: 24 }}>
          <Icon name="alert" size={40}/>
        </div>
        <div style={{ font: `300 26px/30px ${Is.font.display}`, color: Is.color.inkHi, letterSpacing: -0.6 }}>Belum ada driver tersedia</div>
        <div style={{ font: `400 14px/20px ${Is.font.text}`, color: Is.color.inkLo, marginTop: 10, maxWidth: 280, textWrap: 'pretty' }}>
          Maaf, saat ini semua driver sedang sibuk. Coba jadwalkan ulang untuk waktu lain — kamu tidak akan dikenakan biaya.
        </div>
      </div>
      <div style={{ padding: '0 16px 24px', display: 'flex', flexDirection: 'column', gap: 8 }}>
        <MButton variant="primary" size="lg" full>Jadwalkan untuk nanti</MButton>
        <MButton variant="tertiary" size="md" full>Batalkan pesanan</MButton>
      </div>
    </PhoneScreen>
  );
}

Object.assign(window, { ScrIntercityRoute, ScrDatePicker, ScrTracking, ScrOrders, ScrProfile, ScrLaundry, ScrEmpty, ScrLoading, ScrNoDriver });
