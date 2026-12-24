import 'package:flutter/material.dart';
import 'package:mapalus/app/modules/account_settings/widgets/profil_widgets.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Metode pembayaran: what an order can be paid with. Transfer is hidden, here and at
/// checkout, until the app can show the customer an account to pay to.
class MetodePembayaranScreen extends StatelessWidget {
  const MetodePembayaranScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Metode pembayaran'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
        children: const [
          ProfilGroup(
            children: [
              ProfilRow(
                icon: Icons.payments_outlined,
                iconColor: BaseColor.inkHi,
                label: 'Tunai',
                detail: 'Bayar saat pesanan tiba',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
