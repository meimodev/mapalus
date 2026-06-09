// Mapalus — Partner app screens (Merchant + Driver)

const Ps = window.MapalusTokens;

// ───────── MERCHANT DASHBOARD ─────────
function ScrMerchantDash() {
  return (
    <PhoneScreen>
      <div style={{ padding: '4px 16px 8px' }}>
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '8px 0' }}>
          <div>
            <div style={{ font: `400 12px/16px ${Ps.font.text}`, color: Ps.color.inkLo }}>Warung Tinutuan Megamas</div>
            <div style={{ display: 'flex', alignItems: 'center', gap: 6, marginTop: 2 }}>
              <div style={{ width: 8, height: 8, borderRadius: '50%', background: Ps.color.success, boxShadow: `0 0 0 3px ${Ps.color.successSoft}` }}/>
              <span style={{ font: `600 14px/18px ${Ps.font.text}`, color: Ps.color.inkHi }}>Buka · menerima pesanan</span>
            </div>
          </div>
          <button style={{ width: 40, height: 40, borderRadius: '50%', background: Ps.color.surface, border: `1px solid ${Ps.color.border}`, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Ps.color.inkHi }}><Icon name="settings" size={18}/></button>
        </div>
      </div>
      {/* Stats */}
      <div style={{ padding: '0 16px 12px', display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 8 }}>
        {[
          { label: 'Pesanan hari ini', value: '24' },
          { label: 'Pendapatan', value: 'Rp 1,2jt' },
          { label: 'Rating', value: '4.8' },
        ].map((s, i) => (
          <div key={i} style={{ padding: 12, background: Ps.color.surface, border: `1px solid ${Ps.color.border}`, borderRadius: Ps.radius.md }}>
            <div style={{ font: `400 10px/14px ${Ps.font.text}`, color: Ps.color.inkLo, letterSpacing: 0.4, textTransform: 'uppercase' }}>{s.label}</div>
            <div style={{ font: `700 18px/22px ${Ps.font.text}`, color: Ps.color.inkHi, marginTop: 4 }}>{s.value}</div>
          </div>
        ))}
      </div>
      {/* Tabs */}
      <div style={{ padding: '0 16px 12px', display: 'flex', gap: 6 }}>
        {[
          { l: 'Baru', n: 3, active: true },
          { l: 'Diproses', n: 5 },
          { l: 'Siap', n: 2 },
        ].map((t, i) => (
          <button key={t.l} style={{
            flex: 1, padding: '10px 0',
            background: t.active ? Ps.color.brand : Ps.color.surface,
            color: t.active ? Ps.color.onBrand : Ps.color.inkHi,
            border: `1px solid ${t.active ? 'transparent' : Ps.color.border}`,
            borderRadius: Ps.radius.md,
            font: `700 12px/16px ${Ps.font.text}`, cursor: 'pointer',
          }}>{t.l} · {t.n}</button>
        ))}
      </div>
      {/* New order alert (highlighted) */}
      <div style={{ padding: '0 16px 12px' }}>
        <div style={{ padding: 14, background: Ps.color.brandSoft, border: `2px solid ${Ps.color.brand}`, borderRadius: Ps.radius.lg, boxShadow: `0 0 0 6px ${Ps.color.brandRing}` }}>
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 10 }}>
            <MBadge tone="brand">Pesanan baru</MBadge>
            <span style={{ font: `400 11px/14px ${Ps.font.text}`, color: Ps.color.inkLo }}>30 dtk lalu</span>
          </div>
          <div style={{ font: `700 15px/20px ${Ps.font.text}`, color: Ps.color.inkHi }}>#MPL-29481 · 3 item</div>
          <div style={{ font: `400 12px/16px ${Ps.font.text}`, color: Ps.color.ink, marginTop: 4 }}>2× Tinutuan Komplit, 1× Es Kelapa Muda</div>
          <div style={{ display: 'flex', gap: 8, marginTop: 12 }}>
            <MButton variant="secondary" size="sm" full>Tolak</MButton>
            <MButton variant="primary" size="sm" full>Terima</MButton>
          </div>
        </div>
      </div>
      {/* Other orders */}
      <div style={{ padding: '0 16px', display: 'flex', flexDirection: 'column', gap: 10 }}>
        {[
          { id: 'MPL-29478', items: '2 item', time: '2 mnt' },
          { id: 'MPL-29475', items: '5 item', time: '4 mnt' },
        ].map((o, i) => (
          <div key={i} style={{ padding: 14, background: Ps.color.surface, border: `1px solid ${Ps.color.border}`, borderRadius: Ps.radius.md, display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
            <div>
              <div style={{ font: `600 13px/18px ${Ps.font.text}`, color: Ps.color.inkHi }}>#{o.id}</div>
              <div style={{ font: `400 11px/14px ${Ps.font.text}`, color: Ps.color.inkLo, marginTop: 2 }}>{o.items} · {o.time} lalu</div>
            </div>
            <MButton variant="primary" size="sm">Terima</MButton>
          </div>
        ))}
      </div>
    </PhoneScreen>
  );
}

// ───────── DRIVER DASHBOARD ─────────
function ScrDriverDash() {
  return (
    <PhoneScreen>
      <div style={{ padding: '4px 16px 8px' }}>
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '8px 0' }}>
          <div>
            <div style={{ font: `400 12px/16px ${Ps.font.text}`, color: Ps.color.inkLo }}>Halo, Roy</div>
            <div style={{ font: `300 22px/26px ${Ps.font.display}`, color: Ps.color.inkHi, letterSpacing: -0.4, marginTop: 2 }}>Jadwal hari ini</div>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, padding: '6px 12px', background: Ps.color.successSoft, color: Ps.color.success, border: `1px solid ${Ps.color.success}`, borderRadius: 999, font: `600 12px/16px ${Ps.font.text}` }}>
            <div style={{ width: 8, height: 8, borderRadius: '50%', background: Ps.color.success }}/> Aktif
          </div>
        </div>
      </div>
      {/* Earnings */}
      <div style={{ padding: '0 16px 16px' }}>
        <div style={{ padding: 16, background: `linear-gradient(135deg, ${Ps.color.surface}, ${Ps.color.surfaceHi})`, border: `1px solid ${Ps.color.border}`, borderRadius: Ps.radius.lg }}>
          <div style={{ font: `400 11px/14px ${Ps.font.text}`, color: Ps.color.inkLo, letterSpacing: 0.6, textTransform: 'uppercase' }}>Pendapatan hari ini</div>
          <div style={{ font: `300 32px/36px ${Ps.font.display}`, color: Ps.color.inkHi, letterSpacing: -1, marginTop: 8 }}>Rp 245.000</div>
          <div style={{ display: 'flex', gap: 16, marginTop: 12, font: `400 12px/16px ${Ps.font.text}`, color: Ps.color.inkLo }}>
            <span>3 trip selesai</span>
            <span style={{ color: Ps.color.borderStrong }}>·</span>
            <span>5 jam aktif</span>
          </div>
        </div>
      </div>
      {/* Itinerary */}
      <div style={{ padding: '0 16px 8px', font: `700 13px/18px ${Ps.font.text}`, color: Ps.color.inkHi }}>Trip terjadwal</div>
      <div style={{ padding: '0 16px 16px', display: 'flex', flexDirection: 'column', gap: 10 }}>
        {[
          { time: '13:00', from: 'Megamas, Manado', to: 'Tomohon', pax: '2 pax', status: 'Berikutnya', active: true },
          { time: '16:30', from: 'Manado Town Square', to: 'Bitung Pelabuhan', pax: '1 pax', status: 'Terjadwal' },
          { time: '19:00', from: 'Sam Ratulangi Apt.', to: 'Airport SAM', pax: '3 pax', status: 'Terjadwal' },
        ].map((t, i) => (
          <div key={i} style={{ padding: 14, background: t.active ? Ps.color.brandSoft : Ps.color.surface, border: `1px solid ${t.active ? Ps.color.brand : Ps.color.border}`, borderRadius: Ps.radius.lg }}>
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 10 }}>
              <div style={{ font: `700 18px/22px ${Ps.font.text}`, color: Ps.color.inkHi }}>{t.time}</div>
              <span style={{ font: `600 11px/14px ${Ps.font.text}`, color: t.active ? Ps.color.brand : Ps.color.inkLo, padding: '4px 8px', background: t.active ? 'transparent' : Ps.color.surfaceAlt, borderRadius: 999 }}>{t.status}</span>
            </div>
            <div style={{ display: 'flex', alignItems: 'flex-start', gap: 10 }}>
              <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', paddingTop: 4 }}>
                <div style={{ width: 8, height: 8, borderRadius: '50%', background: Ps.color.brand }}/>
                <div style={{ width: 2, height: 24, background: Ps.color.borderStrong }}/>
                <div style={{ width: 8, height: 8, borderRadius: 2, background: Ps.color.danger }}/>
              </div>
              <div style={{ flex: 1, font: `500 13px/20px ${Ps.font.text}`, color: Ps.color.inkHi }}>
                <div>{t.from}</div>
                <div style={{ height: 8 }}/>
                <div>{t.to}</div>
              </div>
              <div style={{ font: `500 11px/14px ${Ps.font.text}`, color: Ps.color.inkLo, alignSelf: 'flex-end' }}>{t.pax}</div>
            </div>
          </div>
        ))}
      </div>
    </PhoneScreen>
  );
}

// ───────── DRIVER ACTIVE JOB ─────────
function ScrDriverActive() {
  return (
    <PhoneScreen>
      <div style={{ padding: 8 }}><MAppBar title="Trip aktif" leading="back"/></div>
      <div style={{ padding: '0 20px 16px' }}>
        <MBadge tone="brand">Menuju penjemputan</MBadge>
        <div style={{ font: `300 30px/34px ${Ps.font.display}`, color: Ps.color.inkHi, letterSpacing: -1, marginTop: 12 }}>Roy, ETA 6 menit</div>
        <div style={{ font: `400 13px/18px ${Ps.font.text}`, color: Ps.color.inkLo, marginTop: 6 }}>Trip #MPL-T-882 · Megamas → Tomohon</div>
      </div>
      {/* Big address card */}
      <div style={{ padding: '0 16px 12px' }}>
        <div style={{ padding: 18, background: Ps.color.surface, border: `1px solid ${Ps.color.border}`, borderRadius: Ps.radius.lg }}>
          <div style={{ font: `600 11px/14px ${Ps.font.text}`, color: Ps.color.brand, letterSpacing: 0.6, textTransform: 'uppercase' }}>Jemput penumpang</div>
          <div style={{ font: `700 22px/28px ${Ps.font.text}`, color: Ps.color.inkHi, marginTop: 8, letterSpacing: -0.3 }}>
            Jl. Piere Tendean, Megamas Blok B-12
          </div>
          <div style={{ font: `500 14px/20px ${Ps.font.text}`, color: Ps.color.inkLo, marginTop: 6 }}>Patokan: depan minimarket, lt. 2</div>
        </div>
      </div>
      {/* Passenger card */}
      <div style={{ padding: '0 16px 12px' }}>
        <div style={{ padding: 14, background: Ps.color.surface, border: `1px solid ${Ps.color.border}`, borderRadius: Ps.radius.lg, display: 'flex', alignItems: 'center', gap: 12 }}>
          <div style={{ width: 44, height: 44, borderRadius: '50%', background: Ps.color.surfaceHi, display: 'flex', alignItems: 'center', justifyContent: 'center', color: Ps.color.inkHi, font: `600 16px/20px ${Ps.font.text}` }}>RP</div>
          <div style={{ flex: 1 }}>
            <div style={{ font: `600 14px/18px ${Ps.font.text}`, color: Ps.color.inkHi }}>Reza Pratama · 2 pax</div>
            <div style={{ font: `400 12px/16px ${Ps.font.text}`, color: Ps.color.inkLo, marginTop: 2 }}>Rp 145.000 · Tunai</div>
          </div>
          <button style={{ width: 40, height: 40, borderRadius: '50%', background: Ps.color.brand, color: Ps.color.onBrand, border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name="phone" size={18}/></button>
        </div>
      </div>
      {/* Nav button */}
      <div style={{ padding: '0 16px 16px' }}>
        <MButton variant="secondary" size="md" full leading={<Icon name="map" size={18}/>}>Buka Google Maps</MButton>
      </div>
      {/* Swipe to confirm */}
      <div style={{ position: 'absolute', left: 16, right: 16, bottom: 24, display: 'flex', justifyContent: 'center' }}>
        <MSwipeConfirm label="Geser untuk jemput penumpang"/>
      </div>
    </PhoneScreen>
  );
}

Object.assign(window, { ScrMerchantDash, ScrDriverDash, ScrDriverActive });
