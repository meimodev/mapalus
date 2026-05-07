import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Mapalus bottom navigation — 4 slots per `screens.html` MTabBar.
///
/// Beranda · Cari · Pesanan · Profil. Brand active, muted ink default.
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
    return MTabBar(
      currentIndex: currentIndex,
      onTap: onTap,
      items: const [
        MTabItem(
          label: 'Beranda',
          icon: Icons.home_outlined,
          activeIcon: Icons.home_rounded,
        ),
        MTabItem(label: 'Cari', icon: Icons.search_rounded),
        MTabItem(
          label: 'Pesanan',
          icon: Icons.inbox_outlined,
          activeIcon: Icons.inbox_rounded,
        ),
        MTabItem(
          label: 'Profil',
          icon: Icons.person_outline_rounded,
          activeIcon: Icons.person_rounded,
        ),
      ],
    );
  }
}
