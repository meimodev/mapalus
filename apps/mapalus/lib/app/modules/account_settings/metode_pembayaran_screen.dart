import 'package:flutter/material.dart';
import 'package:mapalus/app/modules/account_settings/widgets/profil_widgets.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Metode pembayaran: how an order is paid: to the courier, in cash or by transfer. The app
/// itself takes no payment.
class MetodePembayaranScreen extends StatelessWidget {
  const MetodePembayaranScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.canvas,
      appBar: const MAppBar(title: 'Metode pembayaran'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
        children: [
          ProfilGroup(
            children: [
              ProfilRow(
                icon: Icons.payments_outlined,
                iconColor: context.colors.inkHi,
                label: 'Bayar ke kurir',
                detail: 'Tunai atau transfer, saat pesanan tiba',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
