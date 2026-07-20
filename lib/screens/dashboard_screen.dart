import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../widgets/bottom_nav.dart';
import '../theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().loadDashboardStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final stats = provider.dashboardStats;

        final summaryCards = [
          _Card(title: "Today's Sales",
              value: '₱${(stats['todaySales'] as double? ?? 0).toStringAsFixed(2)}',
              change: '+12.5%', icon: Icons.trending_up,
              color: Colors.green, bgColor: const Color(0xFFF0FDF4)),
          _Card(title: 'Total Products',
              value: '${stats['totalProducts'] ?? 156}',
              change: 'in stock', icon: Icons.inventory_2_rounded,
              color: Colors.blue, bgColor: const Color(0xFFEFF6FF)),
          _Card(title: 'Low Stock Alert',
              value: '${stats['lowStockCount'] ?? 0}',
              change: 'Need restock', icon: Icons.warning_rounded,
              color: Colors.orange, bgColor: const Color(0xFFFFF7ED)),
          _Card(title: 'Total Utang',
              value: '₱${(stats['totalUtang'] as double? ?? 0).toStringAsFixed(2)}',
              change: '${stats['utangCustomers'] ?? 0} customers',
              icon: Icons.credit_card_rounded,
              color: Colors.purple, bgColor: const Color(0xFFF5F3FF)),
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
                              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('Good morning! 👋',
                                    style: TextStyle(color: Colors.white70, fontSize: 15)),
                                SizedBox(height: 2),
                                Text("Aling Maria's Store",
                                    style: TextStyle(color: Colors.white,
                                        fontSize: 22, fontWeight: FontWeight.bold)),
                                SizedBox(height: 4),
                                Text('April 5, 2026',
                                    style: TextStyle(color: Colors.white60, fontSize: 13)),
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
                        // Summary cards
                        GridView.count(
                          crossAxisCount: 2, shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.3,
                          children: summaryCards.map((card) => Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                                  blurRadius: 8, offset: const Offset(0, 2))]),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(color: card.bgColor,
                                    borderRadius: BorderRadius.circular(10)),
                                child: Icon(card.icon, color: card.color, size: 20)),
                              const SizedBox(height: 8),
                              Text(card.title,
                                  style: const TextStyle(color: AppTheme.mutedForeground, fontSize: 11)),
                              Text(card.value,
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              Text(card.change, style: TextStyle(color: card.color, fontSize: 11)),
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
                          decoration: BoxDecoration(color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                                blurRadius: 8, offset: const Offset(0, 2))]),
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
                              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('This Week', style: TextStyle(
                                    color: AppTheme.mutedForeground, fontSize: 13)),
                                Text('₱15,200', style: TextStyle(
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
                            const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Text('vs Last Week',
                                  style: TextStyle(color: AppTheme.mutedForeground, fontSize: 13)),
                              Text('+18.2%',
                                  style: TextStyle(color: Colors.green, fontWeight: FontWeight.w600)),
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
  const _Card({required this.title, required this.value, required this.change,
      required this.icon, required this.color, required this.bgColor});
}

class _Action {
  final String title, subtitle, path;
  final IconData icon;
  final List<Color> gradient;
  const _Action({required this.title, required this.subtitle, required this.icon,
      required this.gradient, required this.path});
}
