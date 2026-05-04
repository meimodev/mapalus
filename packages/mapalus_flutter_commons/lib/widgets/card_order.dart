import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

class CardOrder extends StatelessWidget {
  const CardOrder({super.key, required this.order, required this.onPressed});

  final OrderApp order;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(BaseSize.radiusMd),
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
