import 'package:flutter/material.dart';

import '../../shared/admin_widgets.dart';

/// Scaffolded console sections with no wired data yet (ADR-0007, v1 scope:
/// "full console scaffold, 2 wired / 3 stubs").
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => const AdminEmptyState(
    icon: Icons.dashboard_outlined,
    title: 'Dashboard',
    subtitle: 'Ringkasan operasional akan tampil di sini.',
  );
}

class PartnersScreen extends StatelessWidget {
  const PartnersScreen({super.key});

  @override
  Widget build(BuildContext context) => const AdminEmptyState(
    icon: Icons.storefront_outlined,
    title: 'Partner',
    subtitle: 'Manajemen partner akan tampil di sini.',
  );
}

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) => const AdminEmptyState(
    icon: Icons.receipt_long_outlined,
    title: 'Order',
    subtitle: 'Pemantauan order akan tampil di sini.',
  );
}
