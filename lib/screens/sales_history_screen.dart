import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().loadTransactions();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<SaleTransaction> _filtered(List<SaleTransaction> all) => all
      .where((t) => t.receiptNo.toLowerCase().contains(_searchCtrl.text.toLowerCase()))
      .toList();

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final filtered = _filtered(provider.transactions);
        final totalSales = filtered.fold(0.0, (s, t) => s + t.total);

        return Scaffold(
          body: Column(children: [
            // Gradient header
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xFF3B82F6), Color(0xFF0891B2)]),
                borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(28), bottomRight: Radius.circular(28))),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => context.go('/dashboard')),
                      const Text('Sales History',
                          style: TextStyle(color: Colors.white, fontSize: 22,
                              fontWeight: FontWeight.bold)),
                    ]),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: Colors.white24,
                          borderRadius: BorderRadius.circular(16)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Total Sales',
                            style: TextStyle(color: Colors.white70, fontSize: 13)),
                        Text('₱${totalSales.toStringAsFixed(2)}',
                            style: const TextStyle(color: Colors.white, fontSize: 28,
                                fontWeight: FontWeight.bold)),
                        Text('${filtered.length} transactions',
                            style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),

            // Content
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.loadTransactions(),
                child: provider.loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length + 1,
                        itemBuilder: (_, i) {
                          if (i == 0) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: TextField(
                                controller: _searchCtrl,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                    hintText: 'Search receipt number...',
                                    prefixIcon: Icon(Icons.search),
                                    filled: true,
                                    fillColor: Colors.white),
                              ),
                            );
                          }
                          final t = filtered[i - 1];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white, borderRadius: BorderRadius.circular(16),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                                    blurRadius: 6, offset: const Offset(0, 2))]),
                              child: Column(children: [
                                Row(children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(color: const Color(0xFFEFF6FF),
                                        borderRadius: BorderRadius.circular(12)),
                                    child: const Icon(Icons.receipt_long_rounded,
                                        color: Color(0xFF3B82F6), size: 22)),
                                  const SizedBox(width: 12),
                                  Expanded(child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(t.receiptNo,
                                          style: const TextStyle(
                                              fontFamily: 'monospace',
                                              fontWeight: FontWeight.w600, fontSize: 13)),
                                      const SizedBox(height: 2),
                                      Row(children: [
                                        const Icon(Icons.calendar_today_rounded,
                                            size: 12, color: AppTheme.mutedForeground),
                                        const SizedBox(width: 4),
                                        Text('${t.date} • ${t.time}',
                                            style: const TextStyle(
                                                color: AppTheme.mutedForeground, fontSize: 12)),
                                      ]),
                                    ],
                                  )),
                                  Text('₱${t.total.toStringAsFixed(2)}',
                                      style: const TextStyle(fontSize: 18,
                                          color: AppTheme.primary, fontWeight: FontWeight.bold)),
                                ]),
                                const Divider(height: 14),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(children: [
                                      _Badge(label: '${t.itemCount} items'),
                                      const SizedBox(width: 8),
                                      _Badge(label: t.paymentMethod,
                                          color: Colors.green, bg: const Color(0xFFF0FDF4)),
                                    ]),
                                    // Show change given
                                    Text('Change: ₱${t.changeAmount.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                            fontSize: 12, color: AppTheme.mutedForeground)),
                                  ],
                                ),
                                // Show items if any
                                if (t.items.isNotEmpty) ...[
                                  const Divider(height: 12),
                                  ...t.items.map((item) => Padding(
                                    padding: const EdgeInsets.only(bottom: 2),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('${item.productName} x${item.quantity}',
                                            style: const TextStyle(
                                                color: AppTheme.mutedForeground, fontSize: 12)),
                                        Text('₱${item.subtotal.toStringAsFixed(2)}',
                                            style: const TextStyle(fontSize: 12)),
                                      ],
                                    ),
                                  )),
                                ],
                              ]),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ]),
        );
      },
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color? color, bg;
  const _Badge({required this.label, this.color, this.bg});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: bg ?? AppTheme.inputBackground,
        borderRadius: BorderRadius.circular(8)),
    child: Text(label, style: TextStyle(fontSize: 12,
        color: color ?? AppTheme.mutedForeground, fontWeight: FontWeight.w500)));
}
