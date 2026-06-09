// Mapalus DS — Component sections

const Ck = window.MapalusTokens;

function SectionButtons() {
  return (
    <DSSection id="buttons" kicker="Komponen"
      title="Tombol"
      lede="Empat varian, tiga ukuran. Tombol primer membawa aksen brand — gunakan satu per layar untuk aksi utama.">
      <DSBlock title="Varian">
        <DSStage>
          <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap', justifyContent: 'center' }}>
            <MButton variant="primary">Pesan sekarang</MButton>
            <MButton variant="secondary">Lihat detail</MButton>
            <MButton variant="tertiary">Batal</MButton>
            <MButton variant="destructive">Hapus pesanan</MButton>
          </div>
        </DSStage>
      </DSBlock>
      <DSBlock title="Ukuran">
        <DSStage>
          <div style={{ display: 'flex', gap: 12, alignItems: 'center', flexWrap: 'wrap', justifyContent: 'center' }}>
            <MButton variant="primary" size="sm">Kecil</MButton>
            <MButton variant="primary" size="md">Sedang</MButton>
            <MButton variant="primary" size="lg">Besar</MButton>
          </div>
        </DSStage>
      </DSBlock>
      <DSBlock title="Status & ikon">
        <DSStage>
          <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap', justifyContent: 'center' }}>
            <MButton variant="primary" leading={<Icon name="plus" size={18} strokeWidth={2.4}/>}>Tambah</MButton>
            <MButton variant="primary" trailing={<Icon name="arrowRight" size={18} strokeWidth={2.4}/>}>Lanjut</MButton>
            <MButton variant="primary" loading>Memuat</MButton>
            <MButton variant="primary" disabled>Nonaktif</MButton>
          </div>
        </DSStage>
      </DSBlock>
    </DSSection>
  );
}

function SectionInputs() {
  const [v, setV] = React.useState('');
  const [s, setS] = React.useState('Nasi kuning');
  return (
    <DSSection id="inputs" kicker="Komponen"
      title="Input"
      lede="Field tunggal yang konsisten — tinggi 48px, focus ring amber. Pencarian terpisah dengan bentuk pil.">
      <DSBlock title="Text field">
        <DSPanel>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 16, maxWidth: 600 }}>
            <MField label="Nama lengkap" placeholder="Contoh: Reza Pratama" value={v} onChange={(e)=>setV(e.target.value)}/>
            <MField label="Nomor telepon" placeholder="0812 3456 7890" leading={<Icon name="phone" size={18}/>}/>
            <MField label="Alamat pickup" placeholder="Cari lokasi" leading={<Icon name="pin" size={18}/>} hint="Sertakan patokan jika perlu"/>
            <MField label="Kata sandi" type="password" placeholder="Min. 8 karakter" error="Kata sandi terlalu pendek"/>
          </div>
        </DSPanel>
      </DSBlock>
      <DSBlock title="Pencarian">
        <DSPanel>
          <div style={{ maxWidth: 420 }}>
            <MSearch value={s} onChange={(e)=>setS(e.target.value)} placeholder="Cari makanan, toko, atau rute"/>
          </div>
        </DSPanel>
      </DSBlock>
    </DSSection>
  );
}

function SectionCards() {
  const [qty, setQty] = React.useState({ a: 0, b: 2 });
  return (
    <DSSection id="cards" kicker="Komponen"
      title="Kartu"
      lede="Empat tipe kartu untuk konteks utama: layanan, merchant, produk, dan riwayat pesanan.">
      <DSBlock title="Service grid (Beranda)">
        <DSStage>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 130px)', gap: 12 }}>
            <ServiceCard icon="cutlery" label="Makanan"/>
            <ServiceCard icon="basket" label="Belanja"/>
            <ServiceCard icon="hanger" label="Laundry"/>
            <ServiceCard icon="car" label="Antar Kota"/>
          </div>
        </DSStage>
      </DSBlock>
      <DSBlock title="Merchant">
        <DSStage>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 260px)', gap: 16 }}>
            <MerchantCard name="Warung Tinutuan Megamas" kategori="Khas Manado" rating="4.8" eta="20 mnt" distance="1.2 km"/>
            <MerchantCard name="RM Wakeke Ibu Lin" kategori="Seafood" rating="4.9" eta="25 mnt" distance="2.4 km"/>
          </div>
        </DSStage>
      </DSBlock>
      <DSBlock title="Produk (kisi 2 kolom)">
        <DSStage>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 200px)', gap: 12 }}>
            <ProductCard name="Tinutuan Komplit + Cakalang Fufu" harga={32000} qty={qty.a}
              onAdd={() => setQty(q => ({...q, a: q.a + 1}))}
              onSub={() => setQty(q => ({...q, a: Math.max(0, q.a - 1)}))}/>
            <ProductCard name="Bubur Manado spesial pedas" harga={28000} qty={qty.b}
              onAdd={() => setQty(q => ({...q, b: q.b + 1}))}
              onSub={() => setQty(q => ({...q, b: Math.max(0, q.b - 1)}))}/>
          </div>
        </DSStage>
      </DSBlock>
      <DSBlock title="Pesanan (riwayat)">
        <DSStage>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 280px)', gap: 16 }}>
            <OrderCard status="Dalam perjalanan" merchant="Warung Tinutuan Megamas"
              items="3 item" total={87000} time="Hari ini, 12:34"/>
            <OrderCard status="Selesai" merchant="Laundry Kilat Tikala"
              items="Cuci kering 4kg" total={45000} time="Kemarin"/>
          </div>
        </DSStage>
      </DSBlock>
    </DSSection>
  );
}

function SectionNavigation() {
  const [tab, setTab] = React.useState('home');
  return (
    <DSSection id="navigation" kicker="Komponen"
      title="Navigasi"
      lede="Bottom tab bar dengan empat tujuan utama. Top app bar mendukung judul standar dan judul besar.">
      <DSBlock title="Bottom tab bar">
        <DSStage>
          <div style={{ width: 380, background: Ck.color.canvas, borderRadius: Ck.radius.lg, overflow: 'hidden', border: `1px solid ${Ck.color.border}` }}>
            <MTabBar active={tab} onChange={setTab}/>
          </div>
        </DSStage>
      </DSBlock>
      <DSBlock title="Top app bar">
        <DSPanel padded={false}>
          <div style={{ borderBottom: `1px solid ${Ck.color.border}`, padding: 8 }}>
            <MAppBar title="Detail pesanan" leading="back"/>
          </div>
          <div style={{ borderBottom: `1px solid ${Ck.color.border}`, padding: '4px 8px 8px' }}>
            <MAppBar title="Pesanan kamu" large leading="none"/>
          </div>
          <div style={{ padding: 8 }}>
            <MAppBar title="Beranda" leading="none" trailing={
              <button style={{
                width: 40, height: 40, borderRadius: '50%',
                background: Ck.color.surfaceAlt, border: `1px solid ${Ck.color.border}`,
                display: 'flex', alignItems: 'center', justifyContent: 'center',
                color: Ck.color.inkHi, cursor: 'pointer', position: 'relative',
              }}>
                <Icon name="bell" size={18}/>
                <div style={{
                  position: 'absolute', top: 8, right: 10,
                  width: 8, height: 8, background: Ck.color.brand, borderRadius: '50%',
                  border: `2px solid ${Ck.color.surfaceAlt}`,
                }}/>
              </button>
            }/>
          </div>
        </DSPanel>
      </DSBlock>
    </DSSection>
  );
}

function SectionBadges() {
  const [active, setActive] = React.useState('Semua');
  return (
    <DSSection id="badges" kicker="Komponen"
      title="Badge & Chip"
      lede="Label kompak untuk status dan filter. Selalu pasangan teks-warna yang sama agar mudah dipindai.">
      <DSBlock title="Badge">
        <DSStage>
          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', justifyContent: 'center' }}>
            <MBadge tone="neutral">Default</MBadge>
            <MBadge tone="brand">Promo</MBadge>
            <MBadge tone="success">Selesai</MBadge>
            <MBadge tone="warning">Diproses</MBadge>
            <MBadge tone="danger">Dibatalkan</MBadge>
            <MBadge tone="info">Terjadwal</MBadge>
          </div>
        </DSStage>
      </DSBlock>
      <DSBlock title="Chip filter">
        <DSStage>
          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', justifyContent: 'center' }}>
            {['Semua', 'Makanan', 'Belanja', 'Laundry', 'Antar Kota'].map(c => (
              <MChip key={c} active={active === c} onClick={() => setActive(c)}>{c}</MChip>
            ))}
          </div>
        </DSStage>
      </DSBlock>
    </DSSection>
  );
}

function SectionTimeline() {
  const steps = [
    { title: 'Pesanan dikonfirmasi', detail: '12:34 — kasir menerima pesanan' },
    { title: 'Sedang disiapkan', detail: '12:38 — dapur mulai memasak' },
    { title: 'Kurir menjemput', detail: 'Diperkirakan 12:55' },
    { title: 'Pesanan tiba', detail: 'Diperkirakan 13:10' },
  ];
  return (
    <DSSection id="timeline" kicker="Komponen"
      title="Timeline status"
      lede="Vertical stepper untuk pelacakan pesanan. Langkah aktif dilingkari ring amber, langkah selesai diberi check.">
      <DSStage>
        <div style={{ width: 360 }}>
          <MTimeline steps={steps} current={2}/>
        </div>
      </DSStage>
    </DSSection>
  );
}

function SectionSheet() {
  return (
    <DSSection id="sheet" kicker="Komponen"
      title="Bottom sheet & Modal"
      lede="Sheet bawah untuk pilihan kontekstual — tanggal, metode pembayaran, alamat. Header berisi grab handle dan tombol tutup opsional.">
      <DSStage>
        <div style={{ width: 360 }}>
          <MBottomSheet title="Metode pembayaran" onClose={() => {}}>
            <div style={{ display: 'flex', flexDirection: 'column', gap: 8, paddingBottom: 8 }}>
              {[
                { icon: 'cash', label: 'Tunai', detail: 'Bayar saat pesanan tiba' },
                { icon: 'qris', label: 'QRIS', detail: 'Scan dari aplikasi pembayaran' },
                { icon: 'wallet', label: 'E-Wallet', detail: 'OVO, DANA, GoPay' },
              ].map((p, i) => (
                <div key={i} style={{
                  display: 'flex', alignItems: 'center', gap: 12,
                  padding: 14,
                  background: i === 1 ? Ck.color.brandSoft : Ck.color.canvas,
                  border: `1px solid ${i === 1 ? Ck.color.brand : Ck.color.border}`,
                  borderRadius: Ck.radius.md,
                  cursor: 'pointer',
                }}>
                  <div style={{
                    width: 40, height: 40, borderRadius: 10,
                    background: i === 1 ? Ck.color.brand : Ck.color.surfaceAlt,
                    color: i === 1 ? Ck.color.onBrand : Ck.color.inkHi,
                    display: 'flex', alignItems: 'center', justifyContent: 'center',
                  }}>
                    <Icon name={p.icon} size={20}/>
                  </div>
                  <div style={{ flex: 1 }}>
                    <div style={{ font: `600 14px/18px ${Ck.font.text}`, color: Ck.color.inkHi }}>{p.label}</div>
                    <div style={{ font: `400 12px/16px ${Ck.font.text}`, color: Ck.color.inkLo }}>{p.detail}</div>
                  </div>
                  <div style={{
                    width: 20, height: 20, borderRadius: '50%',
                    border: `2px solid ${i === 1 ? Ck.color.brand : Ck.color.borderStrong}`,
                    background: i === 1 ? Ck.color.brand : 'transparent',
                    display: 'flex', alignItems: 'center', justifyContent: 'center',
                  }}>
                    {i === 1 && <div style={{ width: 6, height: 6, background: Ck.color.onBrand, borderRadius: '50%' }}/>}
                  </div>
                </div>
              ))}
            </div>
          </MBottomSheet>
        </div>
      </DSStage>
    </DSSection>
  );
}

function SectionSkeleton() {
  return (
    <DSSection id="skeleton" kicker="Komponen"
      title="Skeleton loader"
      lede="Bentuk skeleton mengikuti layout konten asli — bukan spinner generik. Animasi shimmer halus.">
      <DSStage>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 240px)', gap: 16 }}>
          <DSPanel>
            <MSkeleton h={120} radius={12} style={{ marginBottom: 12 }}/>
            <MSkeleton w="70%" h={14} style={{ marginBottom: 8 }}/>
            <MSkeleton w="40%" h={12}/>
          </DSPanel>
          <DSPanel>
            <div style={{ display: 'flex', gap: 12, alignItems: 'center', marginBottom: 14 }}>
              <MSkeleton w={48} h={48} radius={24}/>
              <div style={{ flex: 1 }}>
                <MSkeleton w="80%" h={14} style={{ marginBottom: 6 }}/>
                <MSkeleton w="50%" h={12}/>
              </div>
            </div>
            <MSkeleton h={10} style={{ marginBottom: 6 }}/>
            <MSkeleton w="90%" h={10} style={{ marginBottom: 6 }}/>
            <MSkeleton w="60%" h={10}/>
          </DSPanel>
        </div>
      </DSStage>
    </DSSection>
  );
}

function SectionSwipe() {
  return (
    <DSSection id="swipe" kicker="Komponen — Driver"
      title="Geser untuk konfirmasi"
      lede="Mencegah salah ketuk saat berkendara. Geser knob >85% untuk mengonfirmasi pickup atau drop-off.">
      <DSStage height={140}>
        <MSwipeConfirm label="Geser untuk jemput penumpang"/>
      </DSStage>
    </DSSection>
  );
}

function SectionCart() {
  return (
    <DSSection id="cart" kicker="Komponen"
      title="Floating cart bar"
      lede="Muncul di atas tab bar saat ada item di keranjang. Mengambang, jelas, dengan total harga selalu terlihat.">
      <DSStage>
        <div style={{ width: 360 }}>
          <MCartBar count={3} total={87000}/>
        </div>
      </DSStage>
    </DSSection>
  );
}

function SectionToast() {
  return (
    <DSSection id="toast" kicker="Komponen"
      title="Toast"
      lede="Notifikasi tidak intrusif di atas layar. Untuk error jaringan, konfirmasi aksi, dan info status.">
      <DSStage>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
          <MToast tone="success" title="Pesanan dikonfirmasi" message="Kurir akan menjemput dalam 5 menit."/>
          <MToast tone="warning" title="Koneksi tidak stabil" message="Mencoba menyambung ulang…"/>
          <MToast tone="danger" title="Pembayaran gagal" message="Saldo e-wallet tidak mencukupi."/>
          <MToast tone="info" message="Promo akhir pekan aktif untuk semua layanan makanan."/>
        </div>
      </DSStage>
    </DSSection>
  );
}

function SectionEmpty() {
  return (
    <DSSection id="empty" kicker="Komponen"
      title="Empty state"
      lede="Ilustrasi geometris halus, judul Fraunces, dan satu CTA. Tidak menggurui, tetap hangat.">
      <DSStage>
        <div style={{ width: 320, background: Ck.color.surface, borderRadius: Ck.radius.lg, border: `1px solid ${Ck.color.border}` }}>
          <MEmpty
            title="Belum ada pesanan"
            message="Yuk mulai pesan makanan, belanja, atau jadwalkan perjalanan kamu di Manado."
            action="Jelajahi layanan"/>
        </div>
      </DSStage>
    </DSSection>
  );
}

Object.assign(window, {
  SectionButtons, SectionInputs, SectionCards, SectionNavigation, SectionBadges,
  SectionTimeline, SectionSheet, SectionSkeleton, SectionSwipe, SectionCart,
  SectionToast, SectionEmpty,
});
