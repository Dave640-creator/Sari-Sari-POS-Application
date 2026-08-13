import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/product_avatar.dart';
import '../theme.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _searchCtrl = TextEditingController();
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().loadProducts();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _isLow(Product p) => p.stock <= p.lowStockThreshold;

  List<Product> _filtered(List<Product> all) => all.where((p) {
        final matchSearch = p.name.toLowerCase().contains(_searchCtrl.text.toLowerCase());
        final matchFilter = _filter == 'all' ||
            (_filter == 'low' && _isLow(p)) ||
            (_filter == 'good' && !_isLow(p));
        return matchSearch && matchFilter;
      }).toList();

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final products = provider.products;
        final filtered = _filtered(products);
        final lowCount = products.where(_isLow).length;
        final goodCount = products.where((p) => !_isLow(p)).length;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Column(children: [
            // Fixed header — plain Column, avoids the Sliver/FlexibleSpaceBar
            // pattern that caused crashes elsewhere in the app.
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Inventory Status',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                        hintText: 'Search inventory...',
                        prefixIcon: Icon(Icons.search)),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    _Chip(label: 'All (${products.length})',
                        icon: Icons.inventory_2_rounded,
                        isActive: _filter == 'all', color: AppTheme.primary,
                        onTap: () => setState(() => _filter = 'all')),
                    const SizedBox(width: 8),
                    _Chip(label: 'Low ($lowCount)',
                        icon: Icons.warning_rounded,
                        isActive: _filter == 'low', color: Colors.orange,
                        onTap: () => setState(() => _filter = 'low')),
                    const SizedBox(width: 8),
                    _Chip(label: 'Good ($goodCount)',
                        icon: Icons.check_circle_rounded,
                        isActive: _filter == 'good', color: Colors.green,
                        onTap: () => setState(() => _filter = 'good')),
                  ]),
                ]),
              ),
            ),

            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.loadProducts(),
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: filtered.length + (lowCount > 0 && _filter == 'all' ? 1 : 0),
                  itemBuilder: (context, i) {
                    // Low stock banner at top
                    if (i == 0 && lowCount > 0 && _filter == 'all') {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7ED),
                            border: Border.all(color: const Color(0xFFFED7AA)),
                            borderRadius: BorderRadius.circular(14)),
                          child: Row(children: [
                            const Icon(Icons.warning_rounded, color: Colors.orange, size: 24),
                            const SizedBox(width: 12),
                            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Text('Low Stock Alert',
                                  style: TextStyle(fontWeight: FontWeight.bold,
                                      color: Color(0xFF92400E))),
                              Text('$lowCount product${lowCount > 1 ? 's' : ''} need restocking — tap one below to restock',
                                  style: const TextStyle(
                                      color: Color(0xFFB45309), fontSize: 13)),
                            ]),
                          ]),
                        ),
                      );
                    }
                    final dataIdx = (lowCount > 0 && _filter == 'all') ? i - 1 : i;
                    if (dataIdx < 0 || dataIdx >= filtered.length) return const SizedBox.shrink();
                    final p = filtered[dataIdx];
                    final low = _isLow(p);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: low
                            ? (AppTheme.isDark(context) ? const Color(0xFF3A2E1F) : const Color(0xFFFFF7ED))
                            : AppTheme.cardColor(context),
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          // Tapping a row jumps straight to Restock — the
                          // action someone actually wants after seeing "low".
                          onTap: () async {
                            await context.push('/products/restock/${p.id}');
                            provider.loadProducts();
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              border: low ? Border.all(color: const Color(0xFFFED7AA)) : null,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                                  blurRadius: 6, offset: const Offset(0, 2))]),
                            child: Row(children: [
                              ProductAvatar(imagePath: p.imagePath, emoji: p.emoji, category: p.category, size: 44, emojiFontSize: 32),
                              const SizedBox(width: 14),
                              Expanded(child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.name, style: const TextStyle(
                                      fontWeight: FontWeight.w600, fontSize: 15)),
                                  Text(p.category, style: const TextStyle(
                                      color: AppTheme.mutedForeground, fontSize: 12)),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: low
                                          ? const Color(0xFFFEF3C7)
                                          : const Color(0xFFF0FDF4),
                                      borderRadius: BorderRadius.circular(8)),
                                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                                      Icon(
                                        low ? Icons.warning_rounded : Icons.check_circle_rounded,
                                        size: 13, color: low ? Colors.orange[800] : Colors.green[800]),
                                      const SizedBox(width: 4),
                                      Text(low ? 'Low Stock' : 'In Stock',
                                          style: TextStyle(fontSize: 12,
                                              color: low ? Colors.orange[800] : Colors.green[800],
                                              fontWeight: FontWeight.w600)),
                                    ]),
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: (p.stock / (p.lowStockThreshold * 2)).clamp(0.0, 1.0),
                                      backgroundColor: AppTheme.inputBackground,
                                      color: low ? Colors.orange : Colors.green,
                                      minHeight: 4,
                                    ),
                                  ),
                                ],
                              )),
                              const SizedBox(width: 8),
                              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                Text('${p.stock}',
                                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold,
                                        color: low ? Colors.orange[800] : Colors.green[800])),
                                const Text('units',
                                    style: TextStyle(
                                        color: AppTheme.mutedForeground, fontSize: 11)),
                              ]),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right_rounded,
                                  color: AppTheme.mutedForeground, size: 22),
                            ]),
                          ),
                        ),
                      ),
                    );
                  },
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

class _Chip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final Color color;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.icon, required this.isActive,
      required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isActive ? color : Colors.transparent,
        border: Border.all(color: isActive ? color : AppTheme.border),
        borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: isActive ? Colors.white : color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12,
            color: isActive ? Colors.white : color, fontWeight: FontWeight.w500)),
      ])));
}
