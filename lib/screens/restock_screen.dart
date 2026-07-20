import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme.dart';

/// Lets the owner log a delivery/purchase from a supplier: quantity received
/// and cost per unit. This bumps stock and records real cost so margin can
/// be calculated, instead of the owner only ever seeing stock counts.
class RestockScreen extends StatefulWidget {
  final int productId;
  const RestockScreen({super.key, required this.productId});

  @override
  State<RestockScreen> createState() => _RestockScreenState();
}

class _RestockScreenState extends State<RestockScreen> {
  final _supplierCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _supplierCtrl.dispose();
    _qtyCtrl.dispose();
    _costCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg, {Color? color}) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
    }
  }

  String _todayLabel() {
    final now = DateTime.now();
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  Future<void> _submit(Product product) async {
    final qty = int.tryParse(_qtyCtrl.text);
    final cost = double.tryParse(_costCtrl.text);
    if (qty == null || qty <= 0) { _snack('Enter a valid quantity received.'); return; }
    if (cost == null || cost <= 0) { _snack('Enter a valid cost per unit.'); return; }

    setState(() => _saving = true);
    try {
      final provider = context.read<AppProvider>();
      await provider.addRestock(RestockRecord(
        productId: product.id,
        productName: product.name,
        supplierName: _supplierCtrl.text.trim().isEmpty ? null : _supplierCtrl.text.trim(),
        quantity: qty,
        costPerUnit: cost,
        date: _todayLabel(),
        createdAt: DateTime.now().toIso8601String(),
      ));
      if (mounted) {
        _snack('Restocked ${product.name}: +$qty units', color: Colors.green);
        context.pop();
      }
    } catch (e) {
      _snack('Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final matches = provider.products.where((p) => p.id == widget.productId);
    final product = matches.isNotEmpty ? matches.first : null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: const Text('Restock Product'),
        elevation: 1,
      ),
      body: product == null
          ? const Center(child: Text('Product not found.'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Colors.white, borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                          blurRadius: 8, offset: const Offset(0, 2))]),
                  child: Row(children: [
                    Text(product.emoji, style: const TextStyle(fontSize: 36)),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(product.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                      Text('Current stock: ${product.stock}${product.isTingi ? ' packs (${product.openPackPieces} loose pcs)' : ''}',
                          style: const TextStyle(color: AppTheme.mutedForeground, fontSize: 13)),
                      Text('Selling price: ₱${product.price.toStringAsFixed(2)}',
                          style: const TextStyle(color: AppTheme.mutedForeground, fontSize: 13)),
                    ])),
                  ]),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity, padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                        blurRadius: 8, offset: const Offset(0, 2))]),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Supplier (optional)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(height: 6),
                    TextField(controller: _supplierCtrl,
                        decoration: const InputDecoration(hintText: 'e.g., ABC Distributors')),
                    const SizedBox(height: 14),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Quantity Received *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        const SizedBox(height: 6),
                        TextField(controller: _qtyCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(hintText: '0')),
                      ])),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Cost per Unit (₱) *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        const SizedBox(height: 6),
                        TextField(controller: _costCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(hintText: '0.00'),
                            onChanged: (_) => setState(() {})),
                      ])),
                    ]),
                    const SizedBox(height: 14),
                    if ((int.tryParse(_qtyCtrl.text) ?? 0) > 0 &&
                        (double.tryParse(_costCtrl.text) ?? 0) > 0) ...[
                      Builder(builder: (context) {
                        final qty = int.tryParse(_qtyCtrl.text) ?? 0;
                        final cost = double.tryParse(_costCtrl.text) ?? 0;
                        final totalCost = qty * cost;
                        final newMargin = product.price - cost;
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: AppTheme.inputBackground, borderRadius: BorderRadius.circular(12)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Total cost: ₱${totalCost.toStringAsFixed(2)}',
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(
                                'New margin at current price: ₱${newMargin.toStringAsFixed(2)} per unit',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: newMargin > 0 ? Colors.green[700] : AppTheme.destructive)),
                          ]),
                        );
                      }),
                    ],
                  ]),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _saving ? null : () => _submit(product),
                  icon: _saving
                      ? const SizedBox(width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.local_shipping_rounded),
                  label: Text(_saving ? 'Saving...' : 'Log Restock'),
                ),
              ]),
            ),
    );
  }
}
