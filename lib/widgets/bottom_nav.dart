import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme.dart';

class BottomNav extends StatelessWidget {
  const BottomNav({super.key});

  void _showMoreSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                  color: AppTheme.border, borderRadius: BorderRadius.circular(2)),
            ),
            _MoreTile(icon: Icons.bar_chart_rounded, label: 'Analytics',
                subtitle: 'Sales trends & best sellers', color: Colors.indigo,
                onTap: () { Navigator.pop(sheetContext); context.push('/analytics'); }),
            _MoreTile(icon: Icons.receipt_long_rounded, label: 'Sales History',
                subtitle: 'Past transactions & receipts', color: Colors.teal,
                onTap: () { Navigator.pop(sheetContext); context.push('/sales-history'); }),
            _MoreTile(icon: Icons.phone_android_rounded, label: 'E-Load & GCash',
                subtitle: 'Log load resale, cash-in/out', color: Colors.cyan,
                onTap: () { Navigator.pop(sheetContext); context.push('/eload'); }),
            _MoreTile(icon: Icons.point_of_sale_rounded, label: 'Cash Count',
                subtitle: 'End-of-day drawer check', color: Colors.blueGrey,
                onTap: () { Navigator.pop(sheetContext); context.push('/cash-count'); }),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    const moreRoutes = ['/analytics', '/sales-history', '/eload', '/cash-count'];
    final isMoreActive = moreRoutes.contains(location);

    final navItems = [
      _NavItem(icon: Icons.home_rounded,          label: 'Home',     path: '/dashboard'),
      _NavItem(icon: Icons.shopping_cart_rounded, label: 'Benta',    path: '/pos'),
      _NavItem(icon: Icons.inventory_2_rounded,   label: 'Paninda',  path: '/products'),
      _NavItem(icon: Icons.credit_card_rounded,   label: 'Utang',    path: '/utang'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.border, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              ...navItems.map((item) {
                final isActive = location == item.path;
                return _NavButton(
                  icon: item.icon,
                  label: item.label,
                  isActive: isActive,
                  onTap: () => context.go(item.path),
                );
              }),
              _NavButton(
                icon: Icons.grid_view_rounded,
                label: 'More',
                isActive: isMoreActive,
                onTap: () => _showMoreSheet(context),
              ),
              _NavButton(
                icon: Icons.settings_rounded,
                label: 'Settings',
                isActive: location == '/settings',
                onTap: () => context.go('/settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bigger, easier-to-hit nav button — full-height tap area (not just the
/// icon+label content), sized for quick taps at a busy counter.
class _NavButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _NavButton({required this.icon, required this.label,
      required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          decoration: BoxDecoration(
            color: isActive ? AppTheme.primary.withOpacity(0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  color: isActive ? AppTheme.primary : AppTheme.mutedForeground,
                  size: 24),
              const SizedBox(height: 3),
              Text(label,
                  style: TextStyle(
                    fontSize: 11,
                    color: isActive ? AppTheme.primary : AppTheme.mutedForeground,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreTile extends StatelessWidget {
  final IconData icon;
  final String label, subtitle;
  final Color color;
  final VoidCallback onTap;
  const _MoreTile({required this.icon, required this.label, required this.subtitle,
      required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(children: [
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(
                color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            Text(subtitle, style: const TextStyle(color: AppTheme.mutedForeground, fontSize: 12)),
          ])),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.mutedForeground),
        ]),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final String path;
  const _NavItem({required this.icon, required this.label, required this.path});
}
