import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';

/// Terima: from here on the order is for a kurir. A shop never delivers (ADR-0013).
void showAcceptSheet(BuildContext context, OrderApp order) => showMSheet(
  context: context,
  builder: (_) => _AcceptSheet(order: order),
);

/// True once the order is rejected.
Future<bool> showRejectSheet(BuildContext context, OrderApp order) async =>
    await showMSheet<bool>(
      context: context,
      builder: (_) => _ReasonSheet(
        title: 'Tolak pesanan',
        subtitle: 'Pilih alasannya. Pelanggan akan melihatnya.',
        placeholder: 'Alasan penolakan…',
        reasons: const [
          'Stok habis',
          'Toko sedang terlalu ramai',
          'Toko akan segera tutup',
          'Harga sudah berubah',
        ],
        action: (repo, reason) => repo.rejectOrder(order.id, reason),
      ),
    ) ??
    false;

/// Batalkan: only while an accepted order still waits for a kurir.
void showCancelSheet(BuildContext context, OrderApp order) => showMSheet(
  context: context,
  builder: (_) => _ReasonSheet(
    title: 'Batalkan pesanan',
    subtitle: 'Beri tahu pelanggan alasan pembatalan.',
    placeholder: 'Alasan pembatalan…',
    action: (repo, reason) => repo.cancelOrder(order.id, reason),
  ),
);

/// Sends the decision and closes the sheet; if it fails the sheet stays and says why.
mixin _Deciding<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool busy = false;
  String? error;

  Future<void> decide(Future<void> Function(OrderRepo repo) action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action(ref.read(orderRepoProvider));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = AppException.messageOf(e);
      });
    }
  }

  /// [button] stays in view above the keyboard while [children] scroll, from their end if [fromEnd].
  Widget layout(
    String title,
    String subtitle, {
    List<Widget> children = const [],
    bool fromEnd = false,
    required Widget button,
  }) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MSheetHeader(title: title, subtitle: subtitle),
        if (children.isNotEmpty)
          Flexible(
            child: SingleChildScrollView(
              reverse: fromEnd,
              padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 12.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 20.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              button,
              if (error case final error?) ...[
                SizedBox(height: 12.h),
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
    ),
  );
}

class _AcceptSheet extends ConsumerStatefulWidget {
  const _AcceptSheet({required this.order});
  final OrderApp order;

  @override
  ConsumerState<_AcceptSheet> createState() => _AcceptSheetState();
}

class _AcceptSheetState extends ConsumerState<_AcceptSheet> with _Deciding {
  int? _ready;

  @override
  Widget build(BuildContext context) => layout(
    'Terima pesanan',
    'Kurir akan mengambil dan mengantar pesanan ini.',
    children: [
      if (widget.order.delivery?.selectedTime.isNow ?? false)
        ReadyTime(
          partnerId: widget.order.partnerId,
          minutes: _ready,
          onChanged: (minutes) => setState(() => _ready = minutes),
        ),
    ],
    button: MButton(
      label: 'Terima & panggil kurir',
      full: true,
      onPressed: busy
          ? null
          : () => decide(
              (repo) => repo.acceptOrder(widget.order.id, readyMinutes: _ready),
            ),
    ),
  );
}

/// In how many minutes the kurir can collect it. The shop's last answer until they choose, which is
/// also what the database takes for null. Only for "antar sekarang": for later, the slot says it.
class ReadyTime extends ConsumerWidget {
  const ReadyTime({
    super.key,
    required this.partnerId,
    required this.minutes,
    required this.onChanged,
  });
  final String partnerId;
  final int? minutes;
  final ValueChanged<int> onChanged;

  static const _choices = [5, 10, 20, 30];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen =
        minutes ?? ref.watch(kurirShopProvider(partnerId)).value?.readyMinutes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Siap diambil dalam', style: context.text.bodyStrong),
        Gap.h8,
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: [
            for (final choice in _choices)
              Semantics(
                button: true,
                selected: choice == chosen,
                child: MChip(
                  label: '$choice mnt',
                  active: choice == chosen,
                  onTap: () => onChanged(choice),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ReasonSheet extends ConsumerStatefulWidget {
  const _ReasonSheet({
    required this.title,
    required this.subtitle,
    required this.placeholder,
    this.reasons = const [],
    required this.action,
  });

  final String title;
  final String subtitle;
  final String placeholder;

  /// To choose from, with "Lainnya" to write another. Without any, the reason is written.
  final List<String> reasons;
  final Future<void> Function(OrderRepo repo, String reason) action;

  @override
  ConsumerState<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends ConsumerState<_ReasonSheet> with _Deciding {
  static const _other = 'Lainnya';

  final _written = TextEditingController();
  String? _chosen;

  bool get _writes => widget.reasons.isEmpty || _chosen == _other;
  String get _reason => _writes ? _written.text.trim() : _chosen ?? '';

  @override
  void dispose() {
    _written.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => layout(
    widget.title,
    widget.subtitle,
    fromEnd: _writes, // the whole field, not only its first line
    children: [
      if (widget.reasons.isNotEmpty)
        RadioGroup<String>(
          groupValue: _chosen,
          onChanged: (reason) => setState(() => _chosen = reason),
          child: Column(
            children: [
              for (final reason in [...widget.reasons, _other])
                RadioListTile(
                  value: reason,
                  contentPadding: EdgeInsets.zero,
                  title: Text(reason, style: context.text.bodyMedium),
                ),
            ],
          ),
        ),
      if (_writes)
        MField(
          placeholder: widget.placeholder,
          controller: _written,
          multiline: true,
          autofocus: true,
          onChanged: (_) => setState(() {}),
        ),
    ],
    button: MButton(
      label: widget.title,
      variant: MButtonVariant.destructive,
      full: true,
      loading: busy,
      onPressed: busy || _reason.isEmpty
          ? null
          : () => decide((repo) => widget.action(repo, _reason)),
    ),
  );
}
