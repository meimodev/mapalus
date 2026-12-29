import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/order_alarm/order_alarm_screen.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// Asks for what the alarm needs, and says so when the phone refuses.
Future<void> allowAlarm(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  if (await ref.read(pushServiceProvider).allowAlarm()) return;
  messenger.showSnackBar(
    const SnackBar(
      content: Text(
        'HP ini tidak akan berdering. Izinkan notifikasi Mapalus Partner '
        'di pengaturan HP.',
      ),
    ),
  );
}

/// Shown only while this phone may not ring, or not full screen.
class AlarmPermissionCard extends ConsumerStatefulWidget {
  const AlarmPermissionCard({super.key});

  @override
  ConsumerState<AlarmPermissionCard> createState() =>
      _AlarmPermissionCardState();
}

class _AlarmPermissionCardState extends ConsumerState<AlarmPermissionCard> {
  late final AppLifecycleListener _lifecycle;
  bool _allowed = true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check); // from the settings
    _check();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final allowed = await AlarmWindow.isAllowed();
    if (mounted) setState(() => _allowed = allowed);
  }

  @override
  Widget build(BuildContext context) => _allowed
      ? const SizedBox.shrink()
      : Padding(
          padding: EdgeInsets.only(bottom: BaseSize.h16),
          child: MCard(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Alarm pesanan belum aktif', style: context.text.h3),
                Gap.h4,
                Text(
                  'Izinkan notifikasi dan layar penuh, supaya pesanan baru '
                  'berdering juga saat HP terkunci.',
                  style: context.text.body,
                ),
                Gap.h12,
                AsyncButton(
                  label: 'Izinkan',
                  variant: MButtonVariant.secondary,
                  action: () async {
                    await allowAlarm(context, ref);
                    await _check();
                  },
                ),
              ],
            ),
          ),
        );
}
