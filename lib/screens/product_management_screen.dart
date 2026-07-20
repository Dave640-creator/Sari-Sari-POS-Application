import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../widgets/bottom_nav.dart';
import '../theme.dart';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() => _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  final _searchCtrl = TextEditingController();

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

  List<Product> _filtered(List<Product> all) => all
      .where((p) => p.name.toLowerCase().contains(_searchCtrl.text.toLowerCase()))
      .toList();

  Future<bool> _verifyPinIfSet(BuildContext context, AppProvider provider) async {
    final hasPin = await provider.hasPin();
    if (!hasPin) return true;
    final ctrl = TextEditingController();
    if (!context.mounted) return false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Enter Owner PIN'),
        content: TextField(controller: ctrl, obscureText: true, maxLength: 4,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(counterText: '')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final valid = await provider.verifyPin(ctrl.text.trim());
              if (context.mounted) Navigator.pop(context, valid);
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  void _confirmDelete(BuildContext context, AppProvider provider, Product product) async {
    if (!await _verifyPinIfSet(context, provider)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Incorrect PIN. Deletion cancelled.')));
      }
      return;
    }
    if (!context.mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Product'),
        content: Text('Delete "${product.name}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await provider.deleteProduct(product.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('"${product.name}" deleted'),
                      backgroundColor: Colors.red));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.destructive),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final filtered = _filtered(provider.products);

        return Scaffold(
          body: Column(children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.loadProducts(),
                child: CustomScrollView(slivers: [
                  SliverAppBar(
                    pinned: true,
                    automaticallyImplyLeading: false,
                    toolbarHeight: kToolbarHeight + 80,
                    flexibleSpace: FlexibleSpaceBar(
                      background: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              const Text('Products',
                                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              ElevatedButton.icon(
                                onPressed: () async {
                                  await context.push('/products/add');
                                  provider.loadProducts();
                                },
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Add'),
                                style: ElevatedButton.styleFrom(
                                    minimumSize: Size.zero,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
                              ),
                            ]),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _searchCtrl,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                  hintText: 'Search products...', prefixIcon: Icon(Icons.search)),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),

                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: provider.loading
                        ? const SliverToBoxAdapter(
                            child: Center(child: Padding(
                                padding: EdgeInsets.all(32),
                                child: CircularProgressIndicator())))
                        : SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                if (index == 0) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Text('${filtered.length} products found',
                                        style: const TextStyle(
                                            color: AppTheme.mutedForeground, fontSize: 13)));
                                }
                                final p = filtered[index - 1];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Colors.white, borderRadius: BorderRadius.circular(16),
                                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                                          blurRadius: 6, offset: const Offset(0, 2))]),
                                    child: Row(children: [
                                      Text(p.emoji, style: const TextStyle(fontSize: 36)),
                                      const SizedBox(width: 14),
                                      Expanded(child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(children: [
                                            Expanded(child: Text(p.name,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w600, fontSize: 15))),
                                            if (p.isTingi)
                                              Container(
                                                margin: const EdgeInsets.only(left: 4),
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                    color: AppTheme.primary.withOpacity(0.12),
                                                    borderRadius: BorderRadius.circular(6)),
                                                child: const Text('Tingi',
                                                    style: TextStyle(fontSize: 10,
                                                        color: AppTheme.primaryDark,
                                                        fontWeight: FontWeight.w600))),
                                            if (p.isFavorite)
                                              const Padding(
                                                padding: EdgeInsets.only(left: 4),
                                                child: Icon(Icons.star_rounded,
                                                    color: Colors.amber, size: 16)),
                                          ]),
                                          Text(p.category,
                                              style: const TextStyle(
                                                  color: AppTheme.mutedForeground, fontSize: 12)),
                                          const SizedBox(height: 4),
                                          Row(children: [
                                            Text('₱${p.price.toStringAsFixed(2)}',
                                                style: const TextStyle(
                                                    color: AppTheme.primary, fontWeight: FontWeight.w600)),
                                            const SizedBox(width: 12),
                                            Text('Stock: ${p.stock}',
                                                style: TextStyle(
                                                    color: p.stock <= p.lowStockThreshold
                                                        ? Colors.orange
                                                        : AppTheme.mutedForeground,
                                                    fontSize: 13)),
                                            if (p.stock <= p.lowStockThreshold)
                                              const Padding(
                                                padding: EdgeInsets.only(left: 4),
                                                child: Icon(Icons.warning_rounded,
                                                    size: 14, color: Colors.orange)),
                                          ]),
                                          if (p.margin != null) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                                'Margin: ₱${p.margin!.toStringAsFixed(2)} (${p.marginPercent!.toStringAsFixed(0)}%)',
                                                style: TextStyle(
                                                    color: p.margin! > 0 ? Colors.green[700] : AppTheme.destructive,
                                                    fontSize: 12, fontWeight: FontWeight.w500)),
                                          ],
                                        ],
                                      )),
                                      Column(children: [
                                        _ActBtn(icon: Icons.local_shipping_rounded,
                                            color: Colors.green, bg: const Color(0xFFF0FDF4),
                                            onTap: () async {
                                              await context.push('/products/restock/${p.id}');
                                              provider.loadProducts();
                                            }),
                                        const SizedBox(height: 8),
                                        _ActBtn(icon: Icons.edit_rounded,
                                            color: Colors.blue, bg: const Color(0xFFEFF6FF),
                                            onTap: () async {
                                              await context.push('/products/edit/${p.id}');
                                              provider.loadProducts();
                                            }),
                                        const SizedBox(height: 8),
                                        _ActBtn(icon: Icons.delete_rounded,
                                            color: Colors.red, bg: const Color(0xFFFEF2F2),
                                            onTap: () => _confirmDelete(context, provider, p)),
                                      ]),
                                    ]),
                                  ),
                                );
                              },
                              childCount: filtered.length + 1,
                            ),
                          ),
                  ),
                ]),
              ),
            ),
            const BottomNav(),
          ]),
        );
      },
    );
  }
}

class _ActBtn extends StatelessWidget {
  final IconData icon;
  final Color color, bg;
  final VoidCallback onTap;
  const _ActBtn({required this.icon, required this.color, required this.bg, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, color: color, size: 20)));
}
