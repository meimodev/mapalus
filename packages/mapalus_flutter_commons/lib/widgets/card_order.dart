import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

class CardOrder extends StatelessWidget {
  const CardOrder({
    super.key,
    required this.order,
    required this.onPressed,
    this.customerName,
    this.itemSummary,
    this.showActions = false,
    this.onAccept,
    this.onReject,
  });

  final OrderApp order;
  final VoidCallback onPressed;
  final String? customerName;
  final String? itemSummary;
  final bool showActions;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final hasMeta = customerName != null || itemSummary != null;
    final hasActions =
        showActions &&
        order.status == OrderStatus.placed &&
        onAccept != null &&
        onReject != null;

    return Container(
      padding: EdgeInsets.all(BaseSize.w12),
      decoration: BoxDecoration(
        color: BaseColor.surface,
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        border: Border.all(color: BaseColor.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasMeta) ...[
            if (customerName != null)
              Text(customerName!, style: BaseTypography.bodyMedium.bold),
            if (itemSummary != null) ...[
              Gap.h4,
              Text(itemSummary!, style: BaseTypography.small.toMuted),
            ],
            Gap.h8,
          ],
          Material(
            borderRadius: BorderRadius.circular(BaseSize.radiusSm),
            color: BaseColor.surface,
            clipBehavior: Clip.hardEdge,
            child: InkWell(
              onTap: onPressed,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: BaseSize.w6,
                  vertical: BaseSize.w6,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('dipesan', style: BaseTypography.small.bold),
                          Text(
                            order.createdAt.EddMMMHHmm,
                            style: BaseTypography.small,
                          ),
                        ],
                      ),
                    ),
                    Gap.w8,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${order.products.length} produk',
                            style: BaseTypography.small,
                          ),
                          Text(
                            order.payment.amount.formatNumberToCurrency(),
                            style: BaseTypography.small,
                          ),
                        ],
                      ),
                    ),
                    Gap.w3,
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: BaseSize.customWidth(100),
                      ),
                      child: _buildCardOrderStatus(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (hasActions) ...[
            Gap.h8,
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _ActionButton(
                  label: 'Tolak',
                  color: BaseColor.danger,
                  onPressed: onReject!,
                ),
                Gap.w8,
                _ActionButton(
                  label: 'Terima',
                  color: BaseColor.success,
                  onPressed: onAccept!,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCardOrderStatus() {
    switch (order.status) {
      case OrderStatus.placed:
        return const _BuildCardOrderStatus(
          title: "Menunggu Konfirmasi",
          textColor: BaseColor.accent,
          underlineColor: BaseColor.accent,
        );
      case OrderStatus.accepted:
        return const _BuildCardOrderStatus(
          title: "Sedang Diproses",
          underlineColor: BaseColor.accent,
        );
      case OrderStatus.claimed:
        return const _BuildCardOrderStatus(
          title: "Kurir Ditugaskan",
          underlineColor: BaseColor.accent,
        );
      case OrderStatus.inTransit:
        return const _BuildCardOrderStatus(
          title: "Kurir Dalam Perjalanan",
          underlineColor: BaseColor.accent,
        );
      case OrderStatus.rejected:
        return _BuildCardOrderStatus(
          title: "Ditolak",
          subTitle: order.lastUpdate.EddMMMHHmm,
          textColor: BaseColor.danger,
          underlineColor: BaseColor.danger,
        );
      case OrderStatus.delivered:
        return _BuildCardOrderStatus(
          title: "Diantar",
          subTitle: order.lastUpdate.EddMMMHHmm,
          textColor: BaseColor.success,
          underlineColor: BaseColor.success,
        );
      case OrderStatus.finished:
        return _BuildCardOrderStatus(
          title: "Selesai",
          subTitle: order.lastUpdate.EddMMMHHmm,
          underlineColor: BaseColor.foreground,
        );
      case OrderStatus.canceled:
        return _BuildCardOrderStatus(
          title: "Dibatalkan",
          textColor: BaseColor.danger,
          subTitle: order.lastUpdate.EddMMMHHmm,
          underlineColor: BaseColor.danger,
        );
    }
  }
}

class _BuildCardOrderStatus extends StatelessWidget {
  const _BuildCardOrderStatus({
    this.underlineColor,
    this.textColor,
    required this.title,
    this.subTitle,
  });

  final Color? underlineColor;
  final Color? textColor;
  final String title;
  final String? subTitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: BaseTypography.small.bold.copyWith(
            color: textColor ?? BaseColor.foreground,
          ),
        ),
        subTitle != null
            ? Text(subTitle!, style: BaseTypography.small)
            : const SizedBox(),
        Gap.h4,
        underlineColor != null
            ? Container(height: 1, color: underlineColor!)
            : const SizedBox(),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: BaseSize.w12,
          vertical: BaseSize.h4,
        ),
        decoration: BoxDecoration(
          color: color.withAlpha(30),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withAlpha(80)),
        ),
        child: Text(label, style: BaseTypography.small.copyWith(color: color)),
      ),
    );
  }
}
