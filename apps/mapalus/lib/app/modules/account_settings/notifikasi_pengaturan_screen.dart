import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/account_settings/widgets/profil_widgets.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Notifikasi. Maps to `screens-pesanan-profil.jsx` ScrNotifPrefs.
///
/// The two headline toggles persist to the user's `notifyOrders` /
/// `notifyPromo` via [UserRepo.updateProfile] (R6); the finer-grained sub
/// toggles remain local (no backing field yet).
class NotifikasiPengaturanScreen extends ConsumerStatefulWidget {
  const NotifikasiPengaturanScreen({super.key});

  @override
  ConsumerState<NotifikasiPengaturanScreen> createState() =>
      _NotifikasiPengaturanScreenState();
}

class _NotifikasiPengaturanScreenState
    extends ConsumerState<NotifikasiPengaturanScreen> {
  // Local-only sub toggles (no model backing).
  final List<_Group> _groups = [
    _Group('Pesanan', [
      const _Toggle('Pesan dari driver', 'Chat & panggilan masuk', true),
      const _Toggle(
        'Pesanan dijadwalkan',
        'Pengingat sebelum slot dimulai',
        true,
      ),
    ]),
    _Group('Promo & Voucher', [
      const _Toggle('Promo akhir pekan', 'Diskon mingguan dari Mapalus', false),
      const _Toggle('Email pemasaran', 'Newsletter bulanan', false),
    ]),
  ];

  Future<void> _setNotifyOrders(UserApp user, bool v) async {
    await ref
        .read(userRepoProvider)
        .updateProfile(user.copyWith(notifyOrders: v));
  }

  Future<void> _setNotifyPromo(UserApp user, bool v) async {
    await ref
        .read(userRepoProvider)
        .updateProfile(user.copyWith(notifyPromo: v));
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Notifikasi'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
        children: [
          const ProfilSectionLabel('Pesanan'),
          ProfilGroup(
            children: [
              _ToggleRow(
                toggle: _Toggle(
                  'Status pesanan',
                  'Konfirmasi, dimasak, di jalan, tiba',
                  user?.notifyOrders ?? true,
                ),
                onChanged: user == null
                    ? null
                    : (v) => _setNotifyOrders(user, v),
              ),
              for (var t = 0; t < _groups[0].toggles.length; t++)
                _ToggleRow(
                  toggle: _groups[0].toggles[t],
                  onChanged: (v) => setState(
                    () => _groups[0].toggles[t] = _groups[0].toggles[t]
                        .copyWith(on: v),
                  ),
                ),
            ],
          ),
          SizedBox(height: 16.h),
          const ProfilSectionLabel('Promo & Voucher'),
          ProfilGroup(
            children: [
              _ToggleRow(
                toggle: _Toggle(
                  'Voucher baru',
                  'Saat ada voucher untuk kamu',
                  user?.notifyPromo ?? true,
                ),
                onChanged: user == null
                    ? null
                    : (v) => _setNotifyPromo(user, v),
              ),
              for (var t = 0; t < _groups[1].toggles.length; t++)
                _ToggleRow(
                  toggle: _groups[1].toggles[t],
                  onChanged: (v) => setState(
                    () => _groups[1].toggles[t] = _groups[1].toggles[t]
                        .copyWith(on: v),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({required this.toggle, required this.onChanged});

  final _Toggle toggle;
  final ValueChanged<bool>? onChanged;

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
