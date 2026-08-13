import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/product_avatar.dart';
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
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Column(children: [
            // Fixed header — plain Column, no Sliver/FlexibleSpaceBar.
            SafeArea(
              bottom: false,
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

            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.loadProducts(),
                child: provider.loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: filtered.length + 1,
                        itemBuilder: (context, index) {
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
                            child: Material(
                              color: AppTheme.cardColor(context),
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () async {
                                  await context.push('/products/edit/${p.id}');
                                  provider.loadProducts();
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: AppTheme.cardShadow(context)),
                                  child: Row(children: [
                                    ProductAvatar(imagePath: p.imagePath, emoji: p.emoji, category: p.category, size: 52),
                                    const SizedBox(width: 14),
                                    Expanded(child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(children: [
                                          Expanded(child: Text(p.name,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w600, fontSize: 15),
                                              maxLines: 1, overflow: TextOverflow.ellipsis)),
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
                                        const SizedBox(height: 3),
                                        Row(children: [
                                          Text('₱${p.price.toStringAsFixed(2)}',
                                              style: const TextStyle(
                                                  color: AppTheme.primary, fontWeight: FontWeight.w600,
                                                  fontSize: 14)),
                                          const SizedBox(width: 10),
                                          Icon(Icons.circle, size: 4,
                                              color: AppTheme.mutedForeground.withOpacity(0.5)),
                                          const SizedBox(width: 10),
                                          Flexible(child: Text('Stock: ${p.stock}',
                                              style: TextStyle(
                                                  color: p.stock <= p.lowStockThreshold
                                                      ? Colors.orange[800]
                                                      : AppTheme.mutedForeground,
                                                  fontWeight: p.stock <= p.lowStockThreshold
                                                      ? FontWeight.w600 : FontWeight.normal,
                                                  fontSize: 13),
                                              overflow: TextOverflow.ellipsis)),
                                          if (p.stock <= p.lowStockThreshold)
                                            const Padding(
                                              padding: EdgeInsets.only(left: 4),
                                              child: Icon(Icons.warning_rounded,
                                                  size: 14, color: Colors.orange)),
                                        ]),
                                      ],
                                    )),
                                    const SizedBox(width: 4),
                                    // Restock: the most frequent day-to-day action, so it
                                    // gets its own big, easy-to-hit button.
                                    _BigIconButton(
                                      icon: Icons.local_shipping_rounded,
                                      color: Colors.green,
                                      bg: const Color(0xFFF0FDF4),
                                      tooltip: 'Restock',
                                      onTap: () async {
                                        await context.push('/products/restock/${p.id}');
                                        provider.loadProducts();
                                      },
                                    ),
                                    // Less-frequent actions tucked behind a full-size overflow
                                    // menu instead of tiny stacked icon buttons.
                                    SizedBox(
                                      width: 44, height: 44,
                                      child: PopupMenuButton<String>(
                                        icon: const Icon(Icons.more_vert_rounded,
                                            color: AppTheme.mutedForeground),
                                        shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12)),
                                        onSelected: (value) async {
                                          if (value == 'edit') {
                                            await context.push('/products/edit/${p.id}');
                                            provider.loadProducts();
                                          } else if (value == 'delete') {
                                            _confirmDelete(context, provider, p);
                                          }
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(value: 'edit', child: Row(children: [
                                            Icon(Icons.edit_outlined, size: 18, color: Colors.blue),
                                            SizedBox(width: 10), Text('Edit'),
                                          ])),
                                          PopupMenuItem(value: 'delete', child: Row(children: [
                                            Icon(Icons.delete_outline, size: 18, color: AppTheme.destructive),
                                            SizedBox(width: 10), Text('Delete'),
                                          ])),
                                        ],
                                      ),
                                    ),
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

/// Minimum 44x44 tap target (vs. the old cramped 36px icon buttons) —
/// easier to hit reliably at a busy counter.
class _BigIconButton extends StatelessWidget {
  final IconData icon;
  final Color color, bg;
  final String tooltip;
  final VoidCallback onTap;
  const _BigIconButton({required this.icon, required this.color, required this.bg,
      required this.tooltip, required this.onTap});
  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: 44, height: 44,
          alignment: Alignment.center,
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    ),
  );
}
