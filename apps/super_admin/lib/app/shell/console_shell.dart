import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';

class AdminNavItem {
  const AdminNavItem(this.path, this.icon, this.label);
  final String path;
  final IconData icon;
  final String label;
}

const kAdminNav = <AdminNavItem>[
  AdminNavItem('/', Icons.dashboard_outlined, 'Dashboard'),
  AdminNavItem('/drivers', Icons.verified_user_outlined, 'Verifikasi kurir'),
  AdminNavItem('/slots', Icons.schedule_outlined, 'Slot pengantaran'),
  AdminNavItem('/partners', Icons.storefront_outlined, 'Partner'),
  AdminNavItem('/orders', Icons.receipt_long_outlined, 'Order'),
  AdminNavItem('/balances', Icons.account_balance_wallet_outlined, 'Saldo'),
];

/// Big-screen shell: an always-visible icon rail that flies out to reveal
/// labels on hover, a top bar, and the routed content region.
class ConsoleShell extends ConsumerStatefulWidget {
  const ConsoleShell({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<ConsoleShell> createState() => _ConsoleShellState();
}

class _ConsoleShellState extends ConsumerState<ConsoleShell> {
  bool _expanded = false;

  static const double _rail = 64;
  static const double _flyout = 240;

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final active = kAdminNav.firstWhere(
      (i) => i.path == '/' ? location == '/' : location.startsWith(i.path),
      orElse: () => kAdminNav.first,
    );

    return Scaffold(
      body: Row(
        children: [
          MouseRegion(
            onEnter: (_) => setState(() => _expanded = true),
            onExit: (_) => setState(() => _expanded = false),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              width: _expanded ? _flyout : _rail,
              decoration: BoxDecoration(
                color: context.colors.surface,
                border: Border(right: BorderSide(color: context.colors.border)),
              ),
              clipBehavior: Clip.hardEdge,
              child: OverflowBox(
                alignment: Alignment.centerLeft,
                minWidth: _rail,
                maxWidth: _flyout,
                child: _RailContent(
                  expanded: _expanded,
                  activePath: active.path,
                  onSignOut: () =>
                      tryOrTell(context, ref.read(userRepoProvider).signOut),
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                _TopBar(title: active.label),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AdminBreak.contentMax,
                      ),
                      child: widget.child,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RailContent extends ConsumerWidget {
  const _RailContent({
    required this.expanded,
    required this.activePath,
    required this.onSignOut,
  });

  final bool expanded;
  final String activePath;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 64,
          child: Center(
            child: Text(
              expanded ? 'Mapalus Admin' : 'M',
              style: context.adminText.h2,
              overflow: TextOverflow.clip,
            ),
          ),
        ),
        Divider(height: 1, color: context.colors.border),
        const SizedBox(height: AdminSpace.x2),
        for (final item in kAdminNav)
          _RailTile(
            item: item,
            expanded: expanded,
            active: item.path == activePath,
          ),
        const Spacer(),
        Divider(height: 1, color: context.colors.border),
        MenuAnchor(
          menuChildren: [
            for (final mode in ThemeMode.values)
              RadioMenuButton(
                value: mode,
                groupValue: ref.watch(currentThemeModeProvider),
                onChanged: (mode) =>
                    ref.read(currentThemeModeProvider.notifier).choose(mode!),
                child: Text(mode.label),
              ),
          ],
          builder: (_, menu, _) => _RailTile(
            item: const AdminNavItem('', Icons.contrast, 'Tampilan'),
            expanded: expanded,
            active: false,
            onTap: () => menu.isOpen ? menu.close() : menu.open(),
          ),
        ),
        _RailTile(
          item: const AdminNavItem('', Icons.logout, 'Keluar'),
          expanded: expanded,
          active: false,
          onTap: onSignOut,
        ),
        const SizedBox(height: AdminSpace.x2),
      ],
    );
  }
}

class _RailTile extends StatelessWidget {
  const _RailTile({
    required this.item,
    required this.expanded,
    required this.active,
    this.onTap,
  });

  final AdminNavItem item;
  final bool expanded;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AdminSpace.x2,
        vertical: 2,
      ),
      child: Material(
        color: active ? context.colors.brandSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(AdminRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AdminRadius.md),
          onTap: onTap ?? () => context.go(item.path),
          child: SizedBox(
            height: 44,
            child: Row(
              children: [
                SizedBox(
                  width: 48,
                  child: Icon(
                    item.icon,
                    size: 20,
                    color: active
                        ? context.colors.brandInk
                        : context.colors.inkLo,
                  ),
                ),
                if (expanded)
                  Expanded(
                    child: Text(
                      item.label,
                      overflow: TextOverflow.ellipsis,
                      style: context.adminText.bodyStrong.copyWith(
                        color: active
                            ? context.colors.inkHi
                            : context.colors.ink,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: AdminSpace.x6),
      decoration: BoxDecoration(
        color: context.colors.canvas,
        border: Border(bottom: BorderSide(color: context.colors.border)),
      ),
      alignment: Alignment.centerLeft,
      child: Text(title, style: context.adminText.h1),
    );
  }
}
