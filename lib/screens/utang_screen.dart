import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../widgets/bottom_nav.dart';
import '../theme.dart';

class UtangScreen extends StatefulWidget {
  const UtangScreen({super.key});

  @override
  State<UtangScreen> createState() => _UtangScreenState();
}

class _UtangScreenState extends State<UtangScreen> {
  final _searchCtrl = TextEditingController();
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().loadCustomers();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Customer> _filtered(List<Customer> customers) {
    return customers.where((c) {
      final matchesSearch =
          c.name.toLowerCase().contains(_searchCtrl.text.toLowerCase());
      final matchesFilter = _filter == 'all' ||
          (_filter == 'overdue' && c.utangStatus == UtangStatus.overdue) ||
          (_filter == 'pending' && c.utangStatus == UtangStatus.pending) ||
          (_filter == 'paid'    && c.utangStatus == UtangStatus.paid);
      return matchesSearch && matchesFilter;
    }).toList();
  }

  _StatusCfg _cfg(UtangStatus s) {
    switch (s) {
      case UtangStatus.paid:
        return _StatusCfg(color: Colors.green, bgColor: const Color(0xFFF0FDF4),
            border: const Color(0xFFBBF7D0), icon: Icons.check_circle_rounded, label: 'Paid');
      case UtangStatus.pending:
        return _StatusCfg(color: Colors.amber[700]!, bgColor: const Color(0xFFFFFBEB),
            border: const Color(0xFFFDE68A), icon: Icons.access_time_rounded, label: 'Pending');
      case UtangStatus.overdue:
        return _StatusCfg(color: Colors.red, bgColor: const Color(0xFFFEF2F2),
            border: const Color(0xFFFECACA), icon: Icons.error_rounded, label: 'Overdue');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final customers = provider.customers;
        final filtered = _filtered(customers);
        final totalUtang = customers.fold(0.0, (s, c) => s + c.totalUtang);
        final overdueCount = customers.where((c) => c.utangStatus == UtangStatus.overdue).length;
        final pendingCount = customers.where((c) => c.utangStatus == UtangStatus.pending).length;

        return Scaffold(
          body: Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => provider.loadCustomers(),
                  child: CustomScrollView(
                    slivers: [
                      // Gradient header
                      SliverToBoxAdapter(
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFA855F7), Color(0xFFEC4899)],
                            ),
                            borderRadius: BorderRadius.only(
                              bottomLeft: Radius.circular(28),
                              bottomRight: Radius.circular(28),
                            ),
                          ),
                          child: SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text('Utang Records',
                                          style: TextStyle(color: Colors.white,
                                              fontSize: 24, fontWeight: FontWeight.bold)),
                                      GestureDetector(
                                        onTap: () => context.push('/utang/add'),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Row(children: [
                                            Icon(Icons.add, size: 18, color: Color(0xFFA855F7)),
                                            SizedBox(width: 4),
                                            Text('Add', style: TextStyle(
                                                color: Color(0xFFA855F7),
                                                fontWeight: FontWeight.w600)),
                                          ]),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Row(children: [
                                    Expanded(child: _StatBox(
                                        label: 'Total Utang',
                                        value: '₱${totalUtang.toStringAsFixed(2)}')),
                                    const SizedBox(width: 12),
                                    Expanded(child: _StatBox(
                                        label: 'Customers',
                                        value: '${customers.length}')),
                                  ]),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Search + filter card
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, -12, 16, 0),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 12, offset: const Offset(0, 4))],
                            ),
                            child: Column(children: [
                              TextField(
                                controller: _searchCtrl,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  hintText: 'Search customers...',
                                  prefixIcon: Icon(Icons.search),
                                ),
                              ),
                              const SizedBox(height: 10),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(children: [
                                  _FilterBadge(label: 'All (${customers.length})',
                                      isActive: _filter == 'all',
                                      activeColor: AppTheme.primary,
                                      onTap: () => setState(() => _filter = 'all')),
                                  const SizedBox(width: 8),
                                  _FilterBadge(label: 'Overdue ($overdueCount)',
                                      isActive: _filter == 'overdue',
                                      activeColor: Colors.red, textColor: Colors.red,
                                      onTap: () => setState(() => _filter = 'overdue')),
                                  const SizedBox(width: 8),
                                  _FilterBadge(label: 'Pending ($pendingCount)',
                                      isActive: _filter == 'pending',
                                      activeColor: Colors.amber[700]!, textColor: Colors.amber[700]!,
                                      onTap: () => setState(() => _filter = 'pending')),
                                  const SizedBox(width: 8),
                                  _FilterBadge(label: 'Paid',
                                      isActive: _filter == 'paid',
                                      activeColor: Colors.green, textColor: Colors.green,
                                      onTap: () => setState(() => _filter = 'paid')),
                                ]),
                              ),
                            ]),
                          ),
                        ),
                      ),

                      // Customer list
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                        sliver: provider.loading
                            ? const SliverToBoxAdapter(
                                child: Center(child: Padding(
                                    padding: EdgeInsets.all(32),
                                    child: CircularProgressIndicator())))
                            : filtered.isEmpty
                                ? SliverToBoxAdapter(
                                    child: Center(
                                      child: Padding(
                                        padding: const EdgeInsets.all(32),
                                        child: Column(children: [
                                          const Icon(Icons.people_outline,
                                              size: 48, color: AppTheme.mutedForeground),
                                          const SizedBox(height: 8),
                                          Text(
                                            _searchCtrl.text.isNotEmpty
                                                ? 'No customers found'
                                                : 'No $_filter records',
                                            style: const TextStyle(
                                                color: AppTheme.mutedForeground)),
                                        ]),
                                      ),
                                    ))
                                : SliverList(
                                    delegate: SliverChildBuilderDelegate(
                                      (_, i) {
                                        final c = filtered[i];
                                        final cfg = _cfg(c.utangStatus);
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 10),
                                          child: GestureDetector(
                                            // FIX: navigate using customer int id
                                            onTap: () => context.push('/customer/${c.id}'),
                                            child: Container(
                                              padding: const EdgeInsets.all(14),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(16),
                                                boxShadow: [BoxShadow(
                                                    color: Colors.black.withOpacity(0.05),
                                                    blurRadius: 6,
                                                    offset: const Offset(0, 2))],
                                              ),
                                              child: Column(children: [
                                                Row(children: [
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(c.name,
                                                            style: const TextStyle(
                                                                fontWeight: FontWeight.w600,
                                                                fontSize: 15)),
                                                        const SizedBox(height: 4),
                                                        Container(
                                                          padding: const EdgeInsets.symmetric(
                                                              horizontal: 8, vertical: 3),
                                                          decoration: BoxDecoration(
                                                            color: cfg.bgColor,
                                                            border: Border.all(color: cfg.border),
                                                            borderRadius: BorderRadius.circular(8),
                                                          ),
                                                          child: Row(
                                                            mainAxisSize: MainAxisSize.min,
                                                            children: [
                                                              Icon(cfg.icon, size: 12, color: cfg.color),
                                                              const SizedBox(width: 4),
                                                              Text(cfg.label,
                                                                  style: TextStyle(
                                                                      fontSize: 12,
                                                                      color: cfg.color,
                                                                      fontWeight: FontWeight.w500)),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Text(
                                                    '₱${c.totalUtang.toStringAsFixed(2)}',
                                                    style: TextStyle(
                                                        fontSize: 20,
                                                        fontWeight: FontWeight.bold,
                                                        color: c.utangStatus == UtangStatus.overdue
                                                            ? Colors.red
                                                            : c.utangStatus == UtangStatus.paid
                                                                ? Colors.green
                                                                : Colors.amber[700]),
                                                  ),
                                                ]),
                                                const Divider(height: 16),
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                  children: [
                                                    Row(children: [
                                                      const Icon(Icons.calendar_today_rounded,
                                                          size: 13, color: AppTheme.mutedForeground),
                                                      const SizedBox(width: 4),
                                                      Text('Due: ${c.dueDate}',
                                                          style: const TextStyle(
                                                              color: AppTheme.mutedForeground,
                                                              fontSize: 12)),
                                                    ]),
                                                    Text('Last: ${c.lastPurchase}',
                                                        style: const TextStyle(
                                                            color: AppTheme.mutedForeground,
                                                            fontSize: 12)),
                                                  ],
                                                ),
                                              ]),
                                            ),
                                          ),
                                        );
                                      },
                                      childCount: filtered.length,
                                    ),
                                  ),
                      ),
                    ],
                  ),
                ),
              ),
              const BottomNav(),
            ],
          ),
        );
      },
    );
  }
}

class _StatusCfg {
  final Color color, bgColor, border;
  final IconData icon;
  final String label;
  const _StatusCfg({required this.color, required this.bgColor,
      required this.border, required this.icon, required this.label});
}

class _StatBox extends StatelessWidget {
  final String label, value;
  const _StatBox({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
      Text(value, style: const TextStyle(color: Colors.white,
          fontSize: 22, fontWeight: FontWeight.bold)),
    ]),
  );
}

class _FilterBadge extends StatelessWidget {
  final String label;
  final bool isActive;
  final Color activeColor;
  final Color? textColor;
  final VoidCallback onTap;
  const _FilterBadge({required this.label, required this.isActive,
      required this.activeColor, this.textColor, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: isActive ? activeColor : Colors.transparent,
        border: Border.all(color: isActive ? activeColor : AppTheme.border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: TextStyle(
          fontSize: 13,
          color: isActive ? Colors.white : (textColor ?? AppTheme.mutedForeground),
          fontWeight: FontWeight.w500)),
    ),
  );
}
