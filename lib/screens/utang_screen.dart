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
      final matchesSearch = c.name.toLowerCase().contains(
        _searchCtrl.text.toLowerCase(),
      );
      final matchesFilter =
          _filter == 'all' ||
          (_filter == 'overdue' && c.utangStatus == UtangStatus.overdue) ||
          (_filter == 'pending' && c.utangStatus == UtangStatus.pending) ||
          (_filter == 'paid' && c.utangStatus == UtangStatus.paid);
      return matchesSearch && matchesFilter;
    }).toList();
  }

  _StatusCfg _cfg(UtangStatus s) {
    switch (s) {
      case UtangStatus.paid:
        return _StatusCfg(
          color: Colors.green,
          bgColor: const Color(0xFFF0FDF4),
          border: const Color(0xFFBBF7D0),
          icon: Icons.check_circle_rounded,
          label: 'Paid',
        );
      case UtangStatus.pending:
        return _StatusCfg(
          color: Colors.amber[700]!,
          bgColor: const Color(0xFFFFFBEB),
          border: const Color(0xFFFDE68A),
          icon: Icons.access_time_rounded,
          label: 'Pending',
        );
      case UtangStatus.overdue:
        return _StatusCfg(
          color: Colors.red,
          bgColor: const Color(0xFFFEF2F2),
          border: const Color(0xFFFECACA),
          icon: Icons.error_rounded,
          label: 'Overdue',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final customers = provider.customers;
        final filtered = _filtered(customers);
        // Match the Dashboard's definition exactly: only customers who still
        // owe something count toward these totals. A customer marked "paid"
        // shouldn't inflate the customer count or total shown here.
        final activeUtangCustomers = customers
            .where((c) => c.utangStatus != UtangStatus.paid)
            .toList();
        final totalUtang = activeUtangCustomers.fold(
          0.0,
          (s, c) => s + c.totalUtang,
        );

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Column(
            children: [
              // Fixed (non-scrolling) header: gradient stats + search + filters.
              // Kept out of a scroll view on purpose — simpler and avoids
              // Sliver/FlexibleSpaceBar layout edge cases entirely.
              SafeArea(
                bottom: false,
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
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Utang Records',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => context.push('/utang/add'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.add,
                                      size: 18,
                                      color: Color(0xFFA855F7),
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Add',
                                      style: TextStyle(
                                        color: Color(0xFFA855F7),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _StatBox(
                                label: 'Total Utang',
                                value: '₱${totalUtang.toStringAsFixed(2)}',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _StatBox(
                                label: 'Customers',
                                value: '${activeUtangCustomers.length}',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Search + filter card
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor(context),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppTheme.cardShadow(context),
                  ),
                  child: Column(
                    children: [
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Search customers...',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _FilterBadge(
                            label: 'All',
                            isActive: _filter == 'all',
                            activeColor: AppTheme.primary,
                            onTap: () => setState(() => _filter = 'all'),
                          ),
                          const SizedBox(width: 8),
                          _FilterBadge(
                            label: 'Overdue',
                            isActive: _filter == 'overdue',
                            activeColor: Colors.red,
                            onTap: () => setState(() => _filter = 'overdue'),
                          ),
                          const SizedBox(width: 8),
                          _FilterBadge(
                            label: 'Pending',
                            isActive: _filter == 'pending',
                            activeColor: Colors.amber[700]!,
                            onTap: () => setState(() => _filter = 'pending'),
                          ),
                          const SizedBox(width: 8),
                          _FilterBadge(
                            label: 'Paid',
                            isActive: _filter == 'paid',
                            activeColor: Colors.green,
                            onTap: () => setState(() => _filter = 'paid'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Scrollable customer list
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => provider.loadCustomers(),
                  child: filtered.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: const [
                            SizedBox(height: 60),
                            Center(
                              child: Text(
                                'No customers found.',
                                style: TextStyle(
                                  color: AppTheme.mutedForeground,
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) {
                            final c = filtered[i];
                            final cfg = _cfg(c.utangStatus);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: GestureDetector(
                                onTap: () => context.push('/customer/${c.id}'),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppTheme.cardColor(context),
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: AppTheme.cardShadow(context),
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  c.name,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 3,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: cfg.bgColor,
                                                    border: Border.all(
                                                      color: cfg.border,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          8,
                                                        ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        cfg.icon,
                                                        size: 12,
                                                        color: cfg.color,
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        cfg.label,
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: cfg.color,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                '₱${c.totalUtang.toStringAsFixed(2)}',
                                                style: TextStyle(
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.bold,
                                                  color:
                                                      c.utangStatus ==
                                                          UtangStatus.overdue
                                                      ? Colors.red
                                                      : c.utangStatus ==
                                                            UtangStatus.paid
                                                      ? Colors.green
                                                      : Colors.amber[700],
                                                ),
                                              ),
                                              const Icon(
                                                Icons.chevron_right_rounded,
                                                color: AppTheme.mutedForeground,
                                                size: 20,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const Divider(height: 16),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.calendar_today_rounded,
                                                size: 13,
                                                color: AppTheme.mutedForeground,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Due: ${c.dueDate}',
                                                style: const TextStyle(
                                                  color:
                                                      AppTheme.mutedForeground,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            'Last: ${c.lastPurchase}',
                                            style: const TextStyle(
                                              color: AppTheme.mutedForeground,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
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
  const _StatusCfg({
    required this.color,
    required this.bgColor,
    required this.border,
    required this.icon,
    required this.label,
  });
}

class _StatBox extends StatelessWidget {
  final String label, value;
  const _StatBox({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white24,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    ),
  );
}

class _FilterBadge extends StatelessWidget {
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;
  const _FilterBadge({
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });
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
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          color: isActive ? Colors.white : AppTheme.mutedForeground,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
}
