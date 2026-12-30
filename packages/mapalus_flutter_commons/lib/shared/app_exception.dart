import 'package:mapalus_flutter_commons/shared/extensions/extensions.dart';

/// A failure the user can be told about. [code] is the name raised by the database, or a Firebase
/// Auth code; [detail] is extra data, such as the new total for `price_changed`, the product for
/// `out_of_stock`, the new stock for `stock_changed` or what is missing for `balance_too_low`.
class AppException implements Exception {
  const AppException(this.code, {this.detail});

  final String code;
  final String? detail;

  /// Ready to show to the user.
  String get message => switch ((code, detail)) {
    ('out_of_stock', final detail?) => 'Stok tidak cukup: $detail',
    ('stock_changed', final detail?) =>
      'Stok baru saja berubah jadi $detail. Cek jumlahnya, lalu simpan lagi',
    ('balance_too_low', final detail?) =>
      'Saldo kurang ${double.parse(detail).formatNumberToCurrency()}',
    _ => _messages[code] ?? 'Terjadi kesalahan, silakan coba lagi',
  };

  /// For any caught [error], including ones that are not an [AppException].
  static String messageOf(Object error) =>
      (error is AppException ? error : const AppException('unknown')).message;

  @override
  String toString() =>
      'AppException($code${detail == null ? '' : ', $detail'})';

  static const _messages = {
    'network': 'Koneksi internet bermasalah, silakan coba lagi',
    'not_found': 'Data tidak ditemukan atau Anda tidak punya akses',
    'not_signed_in': 'Silakan masuk terlebih dahulu',
    'login_failed': 'Gagal masuk, silakan coba lagi',
    'login_again': 'Demi keamanan, silakan masuk ulang lalu coba lagi',
    'not_admin': 'Akun ini bukan admin',

    // Account
    'contact_not_verified':
        'Verifikasi nomor HP atau email Anda terlebih dahulu',
    'name_required': 'Nama wajib diisi',
    'active_order':
        'Masih ada pesanan yang berjalan. Selesaikan dulu sebelum menghapus akun',
    'balance_left':
        'Masih ada saldo, atau isi saldo atau penarikan yang belum selesai. '
        'Hubungi admin sebelum menghapus akun',
    'login_not_removed':
        'Data akun sudah dihapus, tetapi login belum. Untuk menghapusnya, masuk '
        'dan daftar lagi, lalu pilih Hapus akun',
    'email_not_sent':
        'Email terhubung, tetapi tautan verifikasi gagal dikirim. Ketuk Email '
        'di Profil untuk mengirim ulang',
    'contact_already_linked':
        'Nomor HP atau email ini sudah dipakai mitra lain',

    // Orders
    'profile_required': 'Lengkapi pendaftaran Anda terlebih dahulu',
    'cart_invalid': 'Isi keranjang tidak valid',
    'multiple_partners': 'Satu pesanan hanya bisa dari satu mitra',
    'product_unavailable': 'Ada produk yang sudah tidak tersedia',
    'out_of_stock': 'Stok produk tidak cukup',
    'partner_unavailable': 'Mitra sedang tidak menerima pesanan',
    'shop_switched_off': 'Toko dinonaktifkan. Hubungi admin',
    'destination_invalid': 'Pilih alamat pengantaran di peta',
    'slot_unavailable': 'Waktu pengantaran ini tidak tersedia',
    'delivery_fee_not_set':
        'Pesanan belum bisa dibuat, silakan coba lagi nanti',
    'payment_method_invalid': 'Metode pembayaran tidak tersedia',
    'price_changed': 'Harga berubah. Periksa kembali total pesanan Anda',
    'voucher_invalid': 'Voucher tidak berlaku',
    'voucher_used': 'Voucher ini sudah pernah Anda pakai',
    'order_not_available': 'Status pesanan ini sudah berubah',
    'balance_too_low': 'Saldo tidak cukup',
    'withdrawal_amount_invalid': 'Jumlah penarikan tidak valid',
    'bank_account_invalid':
        'Periksa nama bank, nomor rekening, dan nama pemiliknya',
    'withdrawal_pending': 'Masih ada penarikan yang belum selesai',
    'withdrawal_not_approved': 'Setujui penarikan ini dulu',
    'balance_owner_not_found': 'Kurir atau mitra ini tidak ditemukan',
    'withdrawal_not_found': 'Penarikan ini tidak ditemukan',
    'withdrawal_settled': 'Penarikan ini sudah diselesaikan',
    'top_up_pending': 'Isi saldo sebelumnya masih dicek admin',
    'top_up_not_found': 'Permintaan isi saldo ini tidak ditemukan',
    'top_up_settled': 'Permintaan isi saldo ini sudah diselesaikan',
    'proof_required': 'Tambahkan foto bukti transfer',

    // Products
    'stock_changed': 'Stok baru saja berubah. Cek jumlahnya, lalu simpan lagi',

    // Balances, for the admin
    'balance_amount_invalid':
        'Jumlah tidak valid. Isi saldo: Rp 50.000 sampai Rp 1.000.000',
    'balance_entry_invalid': 'Kurir atau mitra ini tidak ditemukan',
    'reason_required': 'Tulis alasannya',
    'reference_required': 'Isi nomor referensi bank',
    'reference_used': 'Nomor referensi ini sudah pernah dicatat',
    'already_recorded':
        'Sudah tercatat sebelumnya dengan isi lain. Periksa riwayat saldo',
    'rate_invalid': 'Pilih penilaian terlebih dahulu',

    // Firebase Auth
    'network-request-failed': 'Koneksi internet bermasalah, silakan coba lagi',
    'invalid-phone-number': 'Nomor HP tidak valid',
    'invalid-verification-code':
        'Kode OTP salah, silakan periksa dan coba lagi',
    'session-expired': 'Kode OTP kedaluwarsa, silakan kirim ulang',
    'too-many-requests': 'Terlalu banyak percobaan, silakan coba lagi nanti',
    'quota-exceeded': 'Terlalu banyak percobaan, silakan coba lagi nanti',
    'invalid-email': 'Email tidak valid',
    'invalid-credential': 'Email atau kata sandi salah',
    'wrong-password': 'Email atau kata sandi salah',
    'user-not-found': 'Email atau kata sandi salah',
    'user-disabled': 'Akun ini dinonaktifkan',
    'weak-password': 'Kata sandi terlalu lemah, gunakan minimal 6 karakter',
    'email-already-in-use': 'Email ini sudah terdaftar, silakan masuk',
    'credential-already-in-use':
        'Nomor HP atau email ini sudah punya akun lain',
    'popup-closed-by-user': 'Jendela Google ditutup sebelum selesai',
    'popup-blocked':
        'Browser memblokir jendela Google. Izinkan pop-up, lalu coba lagi',
    'operation-not-allowed': 'Cara masuk ini belum diaktifkan',
    'provider-already-linked': 'Akun ini sudah punya nomor HP atau email',
    'requires-recent-login':
        'Demi keamanan, silakan masuk ulang lalu coba lagi',
  };
}
