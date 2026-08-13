import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/models.dart';
import '../widgets/bottom_nav.dart';
import '../theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _insights;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      context.read<AppProvider>().loadDashboardStats();
      final data = await context.read<AppProvider>().getSalesInsights();
      if (mounted) setState(() => _insights = data);
    });
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning! 👋';
    if (hour < 18) return 'Good afternoon! 👋';
    return 'Good evening! 👋';
  }

  String _todayLabel() {
    final now = DateTime.now();
    const months = ['January','February','March','April','May','June',
                    'July','August','September','October','November','December'];
    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final stats = provider.dashboardStats;

        final todayPct = _insights?['todayVsYesterdayPct'] as double?;
        final lowStockCount = stats['lowStockCount'] as int? ?? 0;
        final totalUtangAmt = stats['totalUtang'] as double? ?? 0;
        final summaryCards = [
          _Card(title: "Today's Sales",
              value: '₱${(stats['todaySales'] as double? ?? 0).toStringAsFixed(2)}',
              change: todayPct == null ? '—' : '${todayPct >= 0 ? '+' : ''}${todayPct.toStringAsFixed(1)}%',
              icon: Icons.trending_up,
              color: Colors.green, bgColor: const Color(0xFFF0FDF4)),
          // Purely informational — kept visually neutral instead of a
          // decorative color that implied it needed attention like the rest.
          _Card(title: 'Total Products',
              value: '${stats['totalProducts'] ?? 156}',
              change: 'in stock', icon: Icons.inventory_2_rounded,
              color: AppTheme.mutedForeground, bgColor: AppTheme.inputBackground),
          _Card(title: 'Low Stock Alert',
              value: '$lowStockCount',
              change: lowStockCount > 0 ? 'Needs restock' : 'All good',
              icon: Icons.warning_rounded,
              color: Colors.orange, bgColor: const Color(0xFFFFF7ED),
              isActionable: lowStockCount > 0),
          _Card(title: 'Total Utang',
              value: '₱${totalUtangAmt.toStringAsFixed(2)}',
              change: '${stats['utangCustomers'] ?? 0} customers',
              icon: Icons.credit_card_rounded,
              color: Colors.purple, bgColor: const Color(0xFFF5F3FF),
              isActionable: totalUtangAmt > 0),
        ];

        final quickActions = [
          _Action(title: 'New Sale',        subtitle: 'Start selling',     icon: Icons.shopping_cart_rounded, gradient: const [Color(0xFF22C55E), Color(0xFF059669)], path: '/pos'),
          _Action(title: 'Add Product',     subtitle: 'Update inventory',  icon: Icons.add_box_rounded,       gradient: const [Color(0xFF3B82F6), Color(0xFF0891B2)], path: '/products/add'),
          _Action(title: 'View Inventory',  subtitle: 'Check stock',       icon: Icons.inventory_2_rounded,   gradient: const [Color(0xFFA855F7), Color(0xFFEC4899)], path: '/inventory'),
          _Action(title: 'Utang Records',   subtitle: 'Manage credits',    icon: Icons.receipt_long_rounded,  gradient: const [Color(0xFFF97316), Color(0xFFD97706)], path: '/utang'),
          _Action(title: 'E-Load & GCash',  subtitle: 'Log a transaction', icon: Icons.phone_android_rounded, gradient: const [Color(0xFF06B6D4), Color(0xFF0891B2)], path: '/eload'),
          _Action(title: 'Cash Count',      subtitle: 'End-of-day check',  icon: Icons.point_of_sale_rounded, gradient: const [Color(0xFF64748B), Color(0xFF334155)], path: '/cash-count'),
        ];

        return Scaffold(
          body: Column(children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.init(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(children: [
                    // Header
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                            colors: [AppTheme.primary, AppTheme.primaryDark]),
                        borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(28), bottomRight: Radius.circular(28)),
                      ),
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(_greeting(),
                                    style: const TextStyle(color: Colors.white70, fontSize: 15)),
                                const SizedBox(height: 2),
                                const Text("Aling Maria's Store",
                                    style: TextStyle(color: Colors.white,
                                        fontSize: 22, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Text(_todayLabel(),
                                    style: const TextStyle(color: Colors.white60, fontSize: 13)),
                              ]),
                              CircleAvatar(
                                backgroundColor: Colors.white24,
                                child: const Icon(Icons.person, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        // Alerts banner — real data, only shown if Notifications is on
                        if (provider.notificationsEnabled) ...(() {
                          final lowStock = stats['lowStockCount'] as int? ?? 0;
                          final overdueCount = provider.customers
                              .where((c) => c.utangStatus == UtangStatus.overdue).length;
                          if (lowStock == 0 && overdueCount == 0) return <Widget>[];
                          // Overdue money owed to you is more urgent than a
                          // low-stock heads-up, so the banner should look it
                          // — not the same soft amber for both.
                          final isUrgent = overdueCount > 0;
                          final bgColor = isUrgent ? const Color(0xFFFEF2F2) : const Color(0xFFFFFBEB);
                          final borderColor = isUrgent ? const Color(0xFFFECACA) : const Color(0xFFFDE68A);
                          final iconColor = isUrgent ? const Color(0xFFB91C1C) : const Color(0xFFB45309);
                          final bodyColor = isUrgent ? const Color(0xFF991B1B) : const Color(0xFF92400E);
                          return <Widget>[
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                  color: bgColor,
                                  border: Border.all(color: borderColor, width: isUrgent ? 1.5 : 1),
                                  borderRadius: BorderRadius.circular(14)),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  Icon(
                                      isUrgent ? Icons.error_rounded : Icons.notifications_active_rounded,
                                      color: iconColor, size: 18),
                                  const SizedBox(width: 6),
                                  Text('Needs Attention',
                                      style: TextStyle(fontWeight: FontWeight.bold, color: iconColor)),
                                ]),
                                const SizedBox(height: 8),
                                if (lowStock > 0)
                                  GestureDetector(
                                    onTap: () => context.push('/inventory'),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 2),
                                      child: Text('• $lowStock product${lowStock == 1 ? '' : 's'} running low on stock',
                                          style: TextStyle(color: bodyColor, fontSize: 13)),
                                    ),
                                  ),
                                if (overdueCount > 0)
                                  GestureDetector(
                                    onTap: () => context.push('/utang'),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 2),
                                      child: Text('• $overdueCount customer${overdueCount == 1 ? '' : 's'} overdue on utang',
                                          style: TextStyle(color: bodyColor, fontSize: 13,
                                              fontWeight: FontWeight.w600)),
                                    ),
                                  ),
                              ]),
                            ),
                          ];
                        })(),
                        // Summary cards
                        GridView.count(
                          crossAxisCount: 2, shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.3,
                          children: summaryCards.map((card) => Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: AppTheme.cardColor(context),
                              borderRadius: BorderRadius.circular(16),
                              border: card.isActionable
                                  ? Border(left: BorderSide(color: card.color, width: 4))
                                  : null,
                              boxShadow: AppTheme.cardShadow(context)),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(color: card.bgColor,
                                    borderRadius: BorderRadius.circular(10)),
                                child: Icon(card.icon, color: card.color, size: 20)),
                              const SizedBox(height: 8),
                              Text(card.title,
                                  style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 11)),
                              Text(card.value,
                                  style: TextStyle(
                                      fontSize: card.isActionable ? 20 : 18,
                                      fontWeight: FontWeight.bold,
                                      color: card.isActionable ? card.color : AppTheme.textPrimary(context))),
                              Text(card.change, style: TextStyle(color: card.color,
                                  fontSize: 11,
                                  fontWeight: card.isActionable ? FontWeight.w700 : FontWeight.normal)),
                            ]),
                          )).toList(),
                        ),
                        const SizedBox(height: 20),

                        // Quick Actions
                        const Text('Quick Actions',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        GridView.count(
                          crossAxisCount: 2, shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.1,
                          children: quickActions.map((action) => GestureDetector(
                            onTap: () => context.go(action.path),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(begin: Alignment.topLeft,
                                    end: Alignment.bottomRight, colors: action.gradient),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [BoxShadow(color: action.gradient[0].withOpacity(0.3),
                                    blurRadius: 12, offset: const Offset(0, 4))]),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Icon(action.icon, color: Colors.white, size: 32),
                                const Spacer(),
                                Text(action.title, style: const TextStyle(color: Colors.white,
                                    fontSize: 15, fontWeight: FontWeight.bold)),
                                Text(action.subtitle,
                                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
                              ]),
                            ),
                          )).toList(),
                        ),
                        const SizedBox(height: 20),

                        // Sales overview card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: AppTheme.cardColor(context),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: AppTheme.cardShadow(context)),
                          child: Column(children: [
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              const Text('Sales Overview',
                                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                              GestureDetector(
                                onTap: () => context.go('/analytics'),
                                child: const Text('View all',
                                    style: TextStyle(color: AppTheme.primary, fontSize: 13))),
                            ]),
                            const SizedBox(height: 12),
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('This Week', style: TextStyle(
                                    color: AppTheme.textSecondary(context), fontSize: 13)),
                                Text(
                                    _insights == null
                                        ? '—'
                                        : '₱${(_insights!['thisWeek'] as double).toStringAsFixed(2)}',
                                    style: const TextStyle(
                                        fontSize: 26, fontWeight: FontWeight.bold)),
                              ]),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(color: const Color(0xFFF0FDF4),
                                    borderRadius: BorderRadius.circular(12)),
                                child: const Icon(Icons.bar_chart_rounded,
                                    color: Colors.green, size: 32)),
                            ]),
                            const Divider(height: 20),
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Text('vs Last Week',
                                  style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 13)),
                              Builder(builder: (context) {
                                final pct = _insights?['weekVsWeekPct'] as double?;
                                if (pct == null) {
                                  return const Text('—', style: TextStyle(color: AppTheme.mutedForeground));
                                }
                                final positive = pct >= 0;
                                return Text('${positive ? '+' : ''}${pct.toStringAsFixed(1)}%',
                                    style: TextStyle(
                                        color: positive ? Colors.green : AppTheme.destructive,
                                        fontWeight: FontWeight.w600));
                              }),
                            ]),
                          ]),
                        ),
                        const SizedBox(height: 8),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
            const BottomNav(),
          ]),
        );
      },
    );
  }
}

class _Card {
  final String title, value, change;
  final IconData icon;
  final Color color, bgColor;
  // Marks cards that need the owner to actually do something (low stock,
  // overdue-adjacent utang) vs. purely informational ones — used to give
  // them real visual priority instead of every card looking equally urgent.
  final bool isActionable;
  const _Card({required this.title, required this.value, required this.change,
      required this.icon, required this.color, required this.bgColor,
      this.isActionable = false});
}

class _Action {
  final String title, subtitle, path;
  final IconData icon;
  final List<Color> gradient;
  const _Action({required this.title, required this.subtitle, required this.icon,
      required this.gradient, required this.path});
}
