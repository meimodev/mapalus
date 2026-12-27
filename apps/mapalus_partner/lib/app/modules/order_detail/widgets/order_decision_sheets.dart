import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Terima: from here on the order is for a kurir. A shop never delivers (ADR-0013).
void showAcceptSheet(BuildContext context, OrderApp order) => showMSheet(
  context: context,
  builder: (_) => _AcceptSheet(order: order),
);

void showRejectSheet(BuildContext context, OrderApp order) => showMSheet(
  context: context,
  builder: (_) => _ReasonSheet(
    title: 'Tolak pesanan',
    subtitle: 'Beri tahu pelanggan alasan penolakan.',
    placeholder: 'Alasan penolakan…',
    action: (repo, reason) => repo.rejectOrder(order.id, reason),
  ),
);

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
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = AppException.messageOf(e);
      });
    }
  }

  Widget layout(String title, String subtitle, List<Widget> children) =>
      Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MSheetHeader(title: title, subtitle: subtitle),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 20.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...children,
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
  @override
  Widget build(BuildContext context) => layout(
    'Terima pesanan',
    'Kurir akan mengambil dan mengantar pesanan ini.',
    [
      MButton(
        label: 'Terima & panggil kurir',
        full: true,
        onPressed: busy
            ? null
            : () => decide((repo) => repo.acceptOrder(widget.order.id)),
      ),
    ],
  );
}

class _ReasonSheet extends ConsumerStatefulWidget {
  const _ReasonSheet({
    required this.title,
    required this.subtitle,
    required this.placeholder,
    required this.action,
  });

  final String title;
  final String subtitle;
  final String placeholder;
  final Future<void> Function(OrderRepo repo, String reason) action;

  @override
  ConsumerState<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends ConsumerState<_ReasonSheet> with _Deciding {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => layout(widget.title, widget.subtitle, [
    MField(
      placeholder: widget.placeholder,
      controller: _reason,
      multiline: true,
      autofocus: true,
      onChanged: (_) => setState(() {}),
    ),
    SizedBox(height: 16.h),
    MButton(
      label: widget.title,
      variant: MButtonVariant.destructive,
      full: true,
      loading: busy,
      onPressed: busy || _reason.text.trim().isEmpty
          ? null
          : () => decide((repo) => widget.action(repo, _reason.text.trim())),
    ),
  ]);
}
