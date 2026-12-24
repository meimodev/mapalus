import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/account_settings/widgets/profil_widgets.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Notifikasi. Saved as the user's `notifyOrders` and `notifyPromo`, which the database
/// checks before it sends a push.
class NotifikasiPengaturanScreen extends ConsumerWidget {
  const NotifikasiPengaturanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    ValueChanged<bool>? save(UserApp Function(UserApp user, bool on) edit) =>
        user == null
        ? null
        : (on) => tryOrTell(
            context,
            () => ref
                .read(userRepoProvider)
                .updateProfile((user) => edit(user, on)),
          );

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Notifikasi'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
        children: [
          ProfilGroup(
            children: [
              _ToggleRow(
                title: 'Status pesanan',
                sub: 'Konfirmasi, dimasak, di jalan, tiba',
                on: user?.notifyOrders ?? true,
                onChanged: save((user, on) => user.copyWith(notifyOrders: on)),
              ),
              _ToggleRow(
                title: 'Voucher baru',
                sub: 'Saat ada voucher untuk kamu',
                on: user?.notifyPromo ?? true,
                onChanged: save((user, on) => user.copyWith(notifyPromo: on)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.sub,
    required this.on,
    required this.onChanged,
  });

  final String title;
  final String sub;
  final bool on;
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
                  title,
                  style: BaseTypography.body.copyWith(
                    color: BaseColor.inkHi,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  sub,
                  style: BaseTypography.caption.copyWith(
                    color: BaseColor.inkLo,
                  ),
                ),
              ],
            ),
          ),
          Switch(value: on, onChanged: onChanged),
        ],
      ),
    );
  }
}
