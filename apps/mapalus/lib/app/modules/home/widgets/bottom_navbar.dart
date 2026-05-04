import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

/// Mapalus bottom navigation bar — matches reference design
///
/// - Surface background with hairline top border
/// - 72px height with bottom safe area padding
/// - Accent-colored active state, muted default
class MapalusBottomNav extends StatelessWidget {
  const MapalusBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final void Function(int) onTap;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      height: 72 + bottomPadding,
      decoration: const BoxDecoration(
        color: BaseColor.surface,
        border: Border(
          top: BorderSide(color: BaseColor.border, width: 1),
        ),
      ),
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Row(
        children: [
          _NavItem(
            icon: Icons.home_rounded,
            label: 'Beranda',
            active: currentIndex == 0,
            onTap: () => onTap(0),
          ),
          _NavItem(
            icon: Icons.search_rounded,
            label: 'Cari',
            active: currentIndex == 1,
            onTap: () => onTap(1),
          ),
          _NavItem(
            icon: Icons.description_outlined,
            label: 'Pesanan',
            active: currentIndex == 2,
            onTap: () => onTap(2),
          ),
          _NavItem(
            icon: Icons.person_outline_rounded,
            label: 'Profil',
            active: currentIndex == 3,
            onTap: () => onTap(3),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? BaseColor.accent : BaseColor.muted;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: BaseTypography.tab.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
