import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

// ── Dummy data ────────────────────────────────────────────────────────────────

class _DummyOrder {
  final String id;
  final String customerName;
  final String items;
  final String total;
  final String time;
  final _OrderStatus status;

  const _DummyOrder({
    required this.id,
    required this.customerName,
    required this.items,
    required this.total,
    required this.time,
    required this.status,
  });
}

enum _OrderStatus { pending, processing, done }

const _dummyOrders = [
  _DummyOrder(
    id: '#ORD-001',
    customerName: 'Budi Santoso',
    items: 'Nasi Kuning, Ayam Rica, Es Teh',
    total: 'Rp 45.000',
    time: '08:32',
    status: _OrderStatus.pending,
  ),
  _DummyOrder(
    id: '#ORD-002',
    customerName: 'Sari Dewi',
    items: 'Nasi Goreng Spesial, Jus Alpukat',
    total: 'Rp 38.000',
    time: '09:15',
    status: _OrderStatus.processing,
  ),
  _DummyOrder(
    id: '#ORD-003',
    customerName: 'Andi Pratama',
    items: 'Mie Cakalang, Teh Manis',
    total: 'Rp 27.000',
    time: '09:47',
    status: _OrderStatus.done,
  ),
  _DummyOrder(
    id: '#ORD-004',
    customerName: 'Lina Mokoagow',
    items: 'Tinutuan, Perkedel Jagung, Air Mineral',
    total: 'Rp 32.000',
    time: '10:05',
    status: _OrderStatus.pending,
  ),
];

// ── Screen ────────────────────────────────────────────────────────────────────

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenWrapper(
      padding: EdgeInsets.symmetric(horizontal: BaseSize.w24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h24,
          Row(
            children: [
              Expanded(
                child: Text('Orders', style: BaseTypography.display.toAccent),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: BaseSize.w8,
                  vertical: BaseSize.h4,
                ),
                decoration: BoxDecoration(
                  color: BaseColor.accentPill,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_dummyOrders.length} hari ini',
                  style: BaseTypography.small.toAccent,
                ),
              ),
            ],
          ),
          Gap.h4,
          Text(
            'Sabtu, 03 Mei 2025',
            style: BaseTypography.small.toMuted,
          ),
          Gap.h16,
          Expanded(
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              itemCount: _dummyOrders.length,
              separatorBuilder: (_, _) => Gap.h12,
              itemBuilder: (_, index) =>
                  _OrderCard(order: _dummyOrders[index]),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Order Card ────────────────────────────────────────────────────────────────

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final _DummyOrder order;

  Color get _statusColor => switch (order.status) {
        _OrderStatus.pending => BaseColor.accent,
        _OrderStatus.processing => BaseColor.success,
        _OrderStatus.done => BaseColor.muted,
      };

  String get _statusLabel => switch (order.status) {
        _OrderStatus.pending => 'Menunggu',
        _OrderStatus.processing => 'Diproses',
        _OrderStatus.done => 'Selesai',
      };

  @override
  Widget build(BuildContext context) {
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
          Row(
            children: [
              Text(order.id, style: BaseTypography.mono.toMuted),
              Gap.w8,
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: BaseSize.w8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: _statusColor.withAlpha(30),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _statusLabel,
                  style: BaseTypography.tab.copyWith(color: _statusColor),
                ),
              ),
              const Spacer(),
              Text(order.time, style: BaseTypography.small.toMuted),
            ],
          ),
          Gap.h8,
          Text(order.customerName, style: BaseTypography.bodyMedium.bold),
          Gap.h4,
          Text(order.items, style: BaseTypography.small.toMuted),
          Gap.h8,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(order.total, style: BaseTypography.body.toAccent.bold),
              if (order.status == _OrderStatus.pending)
                Row(
                  children: [
                    _ActionButton(
                      label: 'Tolak',
                      color: BaseColor.danger,
                      onPressed: () {},
                    ),
                    Gap.w8,
                    _ActionButton(
                      label: 'Terima',
                      color: BaseColor.success,
                      onPressed: () {},
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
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
        child: Text(
          label,
          style: BaseTypography.small.copyWith(color: color),
        ),
      ),
    );
  }
}
