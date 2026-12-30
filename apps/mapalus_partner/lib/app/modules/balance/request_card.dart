import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// On the dashboard: how a top-up or withdrawal ended, until they close it. This is how they hear of it, also when
/// the push did not arrive. Small, because the orders at hand go first.
class RequestNotice extends StatelessWidget {
  const RequestNotice({
    super.key,
    required this.success,
    required this.title,
    required this.message,
    required this.onSeen,
  });

  final bool success;
  final String title;
  final String message;
  final Future<void> Function() onSeen;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: BaseSize.h16),
    child: Semantics(
      liveRegion: true,
      child: MToast(
        tone: success ? MToastTone.success : MToastTone.danger,
        icon: success ? Icons.check_circle_rounded : Icons.cancel_rounded,
        title: title,
        message: message,
        onClose: () => tryOrTell(context, onSeen),
      ),
    ),
  );
}

/// Under the balance: a top-up or withdrawal while it waits for the admin, and how it ended until it is read.
class RequestCard extends StatelessWidget {
  const RequestCard({
    super.key,
    required this.status,
    required this.at,
    required this.amount,
    this.body,
    required this.note,
    required this.onSeen,
  });

  final (String, MBadgeTone, IconData) status;
  final DateTime at;
  final double amount;
  final String? body;
  final String note;

  /// Null while it waits.
  final Future<void> Function()? onSeen;

  @override
  Widget build(BuildContext context) {
    final (title, tone, icon) = status;
    final quiet = context.text.small.copyWith(color: context.colors.inkLo);
    return Padding(
      padding: EdgeInsets.only(bottom: BaseSize.h16),
      child: Semantics(
        liveRegion: true,
        child: MCard(
          padding: EdgeInsets.all(BaseSize.w16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: BaseSize.w12,
                runSpacing: BaseSize.h4,
                children: [
                  MBadge(label: title, tone: tone, leading: Icon(icon)),
                  Text(at.EddMMMHHmm, style: quiet),
                ],
              ),
              Gap.h12,
              Text(
                amount.formatBalance(),
                // Smaller than the balance above it.
                style: context.text.h2.tabular,
              ),
              if (body case final body?) ...[
                Gap.h4,
                Text(body, style: context.text.body),
              ],
              Gap.h4,
              Text(note, style: quiet),
              if (onSeen case final onSeen?) ...[
                Gap.h16,
                AsyncButton(
                  label: 'Oke, mengerti',
                  variant: MButtonVariant.secondary,
                  action: onSeen,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
