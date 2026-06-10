import 'package:flutter/material.dart';

import '../../shared/admin_widgets.dart';

/// Remaining un-wired console section (Dashboard and Partner are now wired in
/// their own modules; Order monitoring is still scaffold-only).
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) => const AdminEmptyState(
    icon: Icons.receipt_long_outlined,
    title: 'Order',
    subtitle: 'Pemantauan order akan tampil di sini.',
  );
}
