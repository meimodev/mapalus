import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/order_alarm/order_alarm.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// Whether "antar sekarang" orders ring on this phone. Tapping it opens the slide that changes it.
class DutyButton extends ConsumerWidget {
  const DutyButton({super.key, required this.on});
  final bool on;

  @override
  Widget build(BuildContext context, WidgetRef ref) => HeaderIconButton(
    icon: on
        ? Icons.notifications_active_rounded
        : Icons.notifications_off_outlined,
    label: on ? 'Siap terima pesanan' : 'Tidak terima pesanan',
    active: on,
    onTap: () async {
      final changed = await showMSheet<bool>(
        context: context,
        builder: (_) => DutySheet(on: on),
      );
      if (changed == true && !on && context.mounted) {
        await allowAlarm(context, ref);
      }
    },
  );
}

/// Closes with true once the change is saved. If that fails it stays and says why.
class DutySheet extends ConsumerStatefulWidget {
  const DutySheet({super.key, required this.on});

  /// How it is now.
  final bool on;

  @override
  ConsumerState<DutySheet> createState() => _DutySheetState();
}

class _DutySheetState extends ConsumerState<DutySheet> {
  String? _error;

  Future<void> _change() async {
    setState(() => _error = null);
    try {
      await ref.read(driverRepoProvider).setOnDuty(!widget.on);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = AppException.messageOf(e));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MSheetHeader(
        title: widget.on ? 'Kamu siap terima pesanan' : 'Siap terima pesanan?',
        subtitle: widget.on
            ? 'HP berdering saat ada pesanan antar sekarang.'
            : 'HP akan berdering saat ada pesanan antar sekarang.',
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MSwipeToConfirm(
              label: widget.on
                  ? 'Geser untuk nonaktifkan'
                  : 'Geser untuk aktifkan',
              confirmedLabel: 'Menyimpan…',
              onConfirmed: _change,
            ),
            if (_error case final error?) ...[
              Gap.h12,
              Text(
                error,
                textAlign: TextAlign.center,
                style: context.text.small.copyWith(
                  color: context.colors.danger,
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
