import 'package:flutter/material.dart';
import 'package:mapalus/app/modules/account_settings/widgets/profil_widgets.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Notifikasi. Maps to `screens-pesanan-profil.jsx` ScrNotifPrefs.
/// UI-only: toggle state is local (not persisted) per the revamp scope.
class NotifikasiPengaturanScreen extends StatefulWidget {
  const NotifikasiPengaturanScreen({super.key});

  @override
  State<NotifikasiPengaturanScreen> createState() =>
      _NotifikasiPengaturanScreenState();
}

class _NotifikasiPengaturanScreenState
    extends State<NotifikasiPengaturanScreen> {
  final List<_Group> _groups = [
    _Group('Pesanan', [
      const _Toggle(
        'Status pesanan',
        'Konfirmasi, dimasak, di jalan, tiba',
        true,
      ),
      const _Toggle('Pesan dari driver', 'Chat & panggilan masuk', true),
      const _Toggle(
        'Pesanan dijadwalkan',
        'Pengingat sebelum slot dimulai',
        true,
      ),
    ]),
    _Group('Promo & Voucher', [
      const _Toggle('Voucher baru', 'Saat ada voucher untuk kamu', true),
      const _Toggle('Promo akhir pekan', 'Diskon mingguan dari Mapalus', false),
      const _Toggle('Email pemasaran', 'Newsletter bulanan', false),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Notifikasi'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
        children: [
          for (var g = 0; g < _groups.length; g++) ...[
            if (g != 0) SizedBox(height: 16.h),
            ProfilSectionLabel(_groups[g].title),
            ProfilGroup(
              children: [
                for (var t = 0; t < _groups[g].toggles.length; t++)
                  _ToggleRow(
                    toggle: _groups[g].toggles[t],
                    onChanged: (v) => setState(
                      () => _groups[g].toggles[t] = _groups[g].toggles[t]
                          .copyWith(on: v),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({required this.toggle, required this.onChanged});

  final _Toggle toggle;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(14.w),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  toggle.title,
                  style: BaseTypography.body.copyWith(
                    color: BaseColor.inkHi,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  toggle.sub,
                  style: BaseTypography.caption.copyWith(
                    color: BaseColor.inkLo,
                  ),
                ),
              ],
            ),
          ),
          Switch(value: toggle.on, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _Group {
  _Group(this.title, this.toggles);
  final String title;
  final List<_Toggle> toggles;
}

class _Toggle {
  const _Toggle(this.title, this.sub, this.on);
  final String title;
  final String sub;
  final bool on;

  _Toggle copyWith({bool? on}) => _Toggle(title, sub, on ?? this.on);
}
