// Mapalus Screens — design canvas composition

const Sa = window.MapalusTokens;

function ScreensApp() {
  return (
    <DesignCanvas
      title="Mapalus · Layar"
      subtitle="Hi-fi flows untuk konsumen, merchant, dan driver">
      <DCSection id="auth" title="Onboarding & Auth" subtitle="Pintu masuk aplikasi">
        <DCArtboard id="onboarding" label="Onboarding" width={360} height={760}><ScrOnboarding/></DCArtboard>
        <DCArtboard id="login" label="Login · nomor telepon" width={360} height={760}><ScrLogin/></DCArtboard>
        <DCArtboard id="otp" label="Verifikasi OTP" width={360} height={760}><ScrOTP/></DCArtboard>
      </DCSection>

      <DCSection id="home" title="Home & Discovery" subtitle="Beranda dan pencarian">
        <DCArtboard id="home" label="Home" width={360} height={760}><ScrHome/></DCArtboard>
        <DCArtboard id="search" label="Search" width={360} height={760}><ScrSearch/></DCArtboard>
        <DCArtboard id="loading" label="Home · loading skeleton" width={360} height={760}><ScrLoading/></DCArtboard>
      </DCSection>

      <DCSection id="food" title="Makanan & Belanja" subtitle="Browse merchant, pilih item, checkout">
        <DCArtboard id="foodlist" label="Daftar merchant" width={360} height={760}><ScrFoodList/></DCArtboard>
        <DCArtboard id="merchant" label="Detail merchant" width={360} height={760}><ScrMerchantDetail/></DCArtboard>
        <DCArtboard id="product" label="Detail produk" width={360} height={760}><ScrProductDetail/></DCArtboard>
        <DCArtboard id="cart" label="Keranjang" width={360} height={760}><ScrCart/></DCArtboard>
        <DCArtboard id="cartvoucher" label="Keranjang · voucher" width={360} height={760}><ScrCartVoucher/></DCArtboard>
        <DCArtboard id="checkoutmap" label="Pinpoint alamat" width={360} height={760}><ScrCheckoutMap/></DCArtboard>
        <DCArtboard id="payment" label="Pembayaran" width={360} height={760}><ScrPayment/></DCArtboard>
        <DCArtboard id="paydelivery" label="Pembayaran · jadwal antar" width={360} height={760}><ScrPaymentDelivery/></DCArtboard>
      </DCSection>

      <DCSection id="laundry" title="Laundry" subtitle="Layanan cuci & jemput">
        <DCArtboard id="laundry" label="Pilih layanan" width={360} height={760}><ScrLaundry/></DCArtboard>
      </DCSection>

      <DCSection id="intercity" title="Antar Kota" subtitle="Booking perjalanan">
        <DCArtboard id="route" label="Rute & kendaraan" width={360} height={760}><ScrIntercityRoute/></DCArtboard>
        <DCArtboard id="datepicker" label="Pilih tanggal & jam" width={360} height={760}><ScrDatePicker/></DCArtboard>
      </DCSection>

      <DCSection id="tracking" title="Tracking & Riwayat" subtitle="Setelah pesan">
        <DCArtboard id="tracking" label="Tracking pesanan" width={360} height={760}><ScrTracking/></DCArtboard>
        <DCArtboard id="orders" label="Daftar pesanan" width={360} height={760}><ScrOrders/></DCArtboard>
        <DCArtboard id="orderdetail" label="Detail pesanan · aktif" width={360} height={760}><ScrOrderDetail/></DCArtboard>
        <DCArtboard id="orderrate" label="Beri rating" width={360} height={760}><ScrOrderRate/></DCArtboard>
        <DCArtboard id="orderhelp" label="Bantuan pesanan" width={360} height={760}><ScrOrderHelp/></DCArtboard>
        <DCArtboard id="ordercancel" label="Detail · dibatalkan" width={360} height={760}><ScrOrderCancelled/></DCArtboard>
        <DCArtboard id="empty" label="Empty state" width={360} height={760}><ScrEmpty/></DCArtboard>
        <DCArtboard id="nodriver" label="Tidak ada driver" width={360} height={760}><ScrNoDriver/></DCArtboard>
      </DCSection>

      <DCSection id="profile" title="Profil" subtitle="Akun, pembayaran, voucher, bantuan">
        <DCArtboard id="profile" label="Profil · home" width={360} height={760}><ScrProfile/></DCArtboard>
        <DCArtboard id="profileedit" label="Edit profil" width={360} height={760}><ScrProfileEdit/></DCArtboard>
        <DCArtboard id="addresses" label="Alamat tersimpan" width={360} height={760}><ScrSavedAddresses/></DCArtboard>
        <DCArtboard id="paymethods" label="Metode pembayaran" width={360} height={760}><ScrPaymentMethods/></DCArtboard>
        <DCArtboard id="vouchers" label="Voucher saya" width={360} height={760}><ScrVouchers/></DCArtboard>
        <DCArtboard id="notifprefs" label="Notifikasi" width={360} height={760}><ScrNotifPrefs/></DCArtboard>
        <DCArtboard id="help" label="Pusat bantuan" width={360} height={760}><ScrHelp/></DCArtboard>
        <DCArtboard id="settings" label="Pengaturan" width={360} height={760}><ScrSettings/></DCArtboard>
      </DCSection>

      <DCSection id="partner" title="Partner Apps" subtitle="Satu sesi = satu jenis layanan">
        <DCArtboard id="modeswitch" label="Pilih mode partner" width={360} height={760}><ScrPartnerModeSwitch/></DCArtboard>
        <DCArtboard id="merchantdash" label="Merchant · dashboard" width={360} height={760}><ScrMerchantDash/></DCArtboard>
        <DCArtboard id="partnerproduct" label="Merchant · detail produk" width={360} height={760}><ScrPartnerProduct/></DCArtboard>
        <DCArtboard id="driverdash" label="Driver · jadwal hari ini" width={360} height={760}><ScrDriverDash/></DCArtboard>
        <DCArtboard id="driveractive" label="Driver · trip aktif" width={360} height={760}><ScrDriverActive/></DCArtboard>
      </DCSection>
    </DesignCanvas>
  );
}

ReactDOM.createRoot(document.getElementById('root')).render(<ScreensApp/>);
