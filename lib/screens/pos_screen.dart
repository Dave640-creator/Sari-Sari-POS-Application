import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../widgets/bottom_nav.dart';
import '../theme.dart';

class POSScreen extends StatefulWidget {
  const POSScreen({super.key});

  @override
  State<POSScreen> createState() => _POSScreenState();
}

class _POSScreenState extends State<POSScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedCategory = 'All';
  final List<CartItem> _cartItems = [];
  bool _showCart = false;

  final _categories = ['All', 'Drinks', 'Snacks', 'Noodles', 'Canned', 'Toiletries'];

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

  List<Product> _filtered(List<Product> all) => all.where((p) {
        final matchSearch = p.name.toLowerCase().contains(_searchCtrl.text.toLowerCase());
        final matchCat = _selectedCategory == 'All' || p.category == _selectedCategory;
        return matchSearch && matchCat;
      }).toList();

  void _handleProductTap(Product product) {
    if (product.isTingi) {
      _showTingiChooser(product);
    } else {
      _addToCart(product);
    }
  }

  void _showTingiChooser(Product product) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${product.emoji}  ${product.name}',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('This item can be sold whole or per piece (tingi).',
                style: TextStyle(color: AppTheme.mutedForeground, fontSize: 12)),
            const SizedBox(height: 16),
            ListTile(
              tileColor: AppTheme.inputBackground,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              leading: const Icon(Icons.inventory_2_outlined, color: AppTheme.primary),
              title: const Text('Whole Pack', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('₱${product.price.toStringAsFixed(2)}  •  Stock: ${product.stock} packs'),
              enabled: product.stock > 0,
              onTap: product.stock > 0
                  ? () {
                      Navigator.pop(context);
                      _addToCart(product);
                    }
                  : null,
            ),
            const SizedBox(height: 8),
            ListTile(
              tileColor: AppTheme.inputBackground,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              leading: const Icon(Icons.view_module_outlined, color: AppTheme.primary),
              title: const Text('Per Piece (Tingi)', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('₱${product.piecePrice.toStringAsFixed(2)} / piece  •  '
                  '${product.openPackPieces} pcs already open'
                  '${product.stock > 0 ? ' + can open more packs' : ''}'),
              enabled: product.openPackPieces > 0 || product.stock > 0,
              onTap: (product.openPackPieces > 0 || product.stock > 0)
                  ? () {
                      Navigator.pop(context);
                      _addToCart(product, isPiece: true);
                    }
                  : null,
            ),
          ]),
        ),
      ),
    );
  }

  void _addToCart(Product product, {bool isPiece = false}) {
    setState(() {
      final idx = _cartItems.indexWhere(
          (c) => c.product.id == product.id && c.isPiece == isPiece);
      if (idx >= 0) {
        _cartItems[idx].quantity++;
      } else {
        _cartItems.add(CartItem(product: product, isPiece: isPiece));
      }
      _showCart = true;
    });
  }

  void _updateQty(int productId, bool isPiece, int delta) {
    setState(() {
      final idx = _cartItems.indexWhere(
          (c) => c.product.id == productId && c.isPiece == isPiece);
      if (idx >= 0) {
        _cartItems[idx].quantity += delta;
        if (_cartItems[idx].quantity <= 0) _cartItems.removeAt(idx);
      }
    });
  }

  double get _total => _cartItems.fold(0, (s, c) => s + c.subtotal);
  int get _totalItems => _cartItems.fold(0, (s, c) => s + c.quantity);

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final products = provider.products;
        final filtered = _filtered(products);
        final favorites = products.where((p) => p.isFavorite).toList();

        return Scaffold(
          body: Stack(
            children: [
              Column(
                children: [
                  // Sticky header
                  Container(
                    color: Colors.white,
                    child: SafeArea(
                      bottom: false,
                      child: Column(children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text('Point of Sale',
                                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _searchCtrl,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                  hintText: 'Search products...', prefixIcon: Icon(Icons.search)),
                            ),
                            const SizedBox(height: 10),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: _categories.map((cat) {
                                  final active = _selectedCategory == cat;
                                  return GestureDetector(
                                    onTap: () => setState(() => _selectedCategory = cat),
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 8),
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: active ? AppTheme.primary : Colors.transparent,
                                        border: Border.all(color: active ? AppTheme.primary : AppTheme.border),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(cat, style: TextStyle(
                                          color: active ? Colors.white : AppTheme.mutedForeground,
                                          fontSize: 13, fontWeight: FontWeight.w500)),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ]),
                        ),
                        const Divider(height: 1),
                      ]),
                    ),
                  ),

                  Expanded(
                    child: provider.loading
                        ? const Center(child: CircularProgressIndicator())
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
                            children: [
                              if (_selectedCategory == 'All' && favorites.isNotEmpty) ...[
                                Row(children: [
                                  const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                                  const SizedBox(width: 6),
                                  const Text('Favorites',
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                ]),
                                const SizedBox(height: 10),
                                _ProductGrid(products: favorites, cart: _cartItems, onTap: _handleProductTap),
                                const SizedBox(height: 20),
                              ],
                              Text(
                                _selectedCategory == 'All' ? 'All Products' : _selectedCategory,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 10),
                              _ProductGrid(products: filtered, cart: _cartItems, onTap: _handleProductTap),
                            ],
                          ),
                  ),
                  const BottomNav(),
                ],
              ),

              // Cart float button
              if (_cartItems.isNotEmpty)
                Positioned(
                  bottom: kBottomNavigationBarHeight + 16 + MediaQuery.of(context).padding.bottom,
                  left: 16, right: 16,
                  child: GestureDetector(
                    onTap: () => setState(() => _showCart = !_showCart),
                    child: Container(
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppTheme.primary, AppTheme.primaryDark]),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: AppTheme.primary.withOpacity(0.4),
                            blurRadius: 12, offset: const Offset(0, 4))]),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.shopping_bag_rounded, color: Colors.white),
                        const SizedBox(width: 8),
                        Text(
                          'View Cart ($_totalItems)  •  ₱${_total.toStringAsFixed(2)}',
                          style: const TextStyle(color: Colors.white,
                              fontSize: 15, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                ),

              // Cart sheet
              if (_showCart && _cartItems.isNotEmpty)
                GestureDetector(
                  onTap: () => setState(() => _showCart = false),
                  child: Container(
                    color: Colors.black54,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: GestureDetector(
                        onTap: () {},
                        child: Container(
                          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
                          decoration: const BoxDecoration(color: Colors.white,
                              borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                const Text('Cart Items',
                                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                                IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: () => setState(() => _showCart = false)),
                              ]),
                            ),
                            Flexible(
                              child: ListView.separated(
                                shrinkWrap: true,
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: _cartItems.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final item = _cartItems[i];
                                  return Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(color: AppTheme.inputBackground,
                                        borderRadius: BorderRadius.circular(12)),
                                    child: Row(children: [
                                      Text(item.product.emoji, style: const TextStyle(fontSize: 28)),
                                      const SizedBox(width: 12),
                                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        Text(item.isPiece
                                                ? '${item.product.name} (per piece)'
                                                : item.product.name,
                                            style: const TextStyle(fontWeight: FontWeight.w500)),
                                        Text('₱${item.unitPrice.toStringAsFixed(2)} / ${item.unitLabel}',
                                            style: const TextStyle(color: AppTheme.primary)),
                                      ])),
                                      Row(children: [
                                        _QtyBtn(icon: Icons.remove,
                                            onTap: () => _updateQty(item.product.id, item.isPiece, -1)),
                                        SizedBox(width: 32, child: Text('${item.quantity}',
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(fontWeight: FontWeight.bold))),
                                        _QtyBtn(icon: Icons.add, isPrimary: true,
                                            onTap: () => _updateQty(item.product.id, item.isPiece, 1)),
                                        const SizedBox(width: 4),
                                        GestureDetector(
                                          onTap: () => setState(() => _cartItems.removeWhere(
                                              (c) => c.product.id == item.product.id && c.isPiece == item.isPiece)),
                                          child: const Icon(Icons.close, size: 18, color: AppTheme.destructive)),
                                      ]),
                                    ]),
                                  );
                                },
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(16, 12, 16,
                                  16 + MediaQuery.of(context).padding.bottom),
                              child: Column(children: [
                                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                  Text('Total ($_totalItems items)',
                                      style: const TextStyle(fontSize: 16)),
                                  Text('₱${_total.toStringAsFixed(2)}',
                                      style: const TextStyle(fontSize: 18,
                                          color: AppTheme.primary, fontWeight: FontWeight.bold)),
                                ]),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  onPressed: () {
                                    setState(() => _showCart = false);
                                    context.push('/checkout', extra: {
                                      'cartItems': List<CartItem>.from(_cartItems),
                                      'totalAmount': _total,
                                    });
                                  },
                                  child: const Text('Proceed to Checkout'),
                                ),
                              ]),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ProductGrid extends StatelessWidget {
  final List<Product> products;
  final List<CartItem> cart;
  final void Function(Product) onTap;
  const _ProductGrid({required this.products, required this.cart, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 0.9),
      itemCount: products.length,
      itemBuilder: (_, i) {
        final p = products[i];
        final inCart = cart.where((c) => c.product.id == p.id).fold(0, (s, c) => s + c.quantity);
        final available = p.stock > 0 || (p.isTingi && p.openPackPieces > 0);
        return GestureDetector(
          onTap: available ? () => onTap(p) : null,
          child: Opacity(
            opacity: available ? 1.0 : 0.5,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                    blurRadius: 6, offset: const Offset(0, 2))]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(child: Text(p.emoji, style: const TextStyle(fontSize: 36))),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: Text(p.name,
                      style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                      maxLines: 1, overflow: TextOverflow.ellipsis)),
                  if (p.isTingi)
                    Container(
                      margin: const EdgeInsets.only(left: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(5)),
                      child: const Text('tingi',
                          style: TextStyle(fontSize: 9, color: AppTheme.primaryDark,
                              fontWeight: FontWeight.w600))),
                ]),
                Text('₱${p.price.toStringAsFixed(2)}',
                    style: const TextStyle(color: AppTheme.primary,
                        fontSize: 14, fontWeight: FontWeight.bold)),
                const Spacer(),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Stock: ${p.stock}',
                      style: TextStyle(
                          color: p.stock <= p.lowStockThreshold
                              ? Colors.orange
                              : AppTheme.mutedForeground,
                          fontSize: 11)),
                  if (inCart > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(8)),
                      child: Text('$inCart', style: const TextStyle(
                          color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)))
                  else
                    Icon(p.stock > 0 ? Icons.add : Icons.block_rounded,
                        size: 18, color: p.stock > 0 ? AppTheme.primary : AppTheme.mutedForeground),
                ]),
              ]),
            ),
          ),
        );
      },
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;
  const _QtyBtn({required this.icon, this.isPrimary = false, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 28, height: 28,
      decoration: BoxDecoration(
          color: isPrimary ? AppTheme.primary : AppTheme.inputBackground,
          borderRadius: BorderRadius.circular(6)),
      child: Icon(icon, size: 16, color: isPrimary ? Colors.white : AppTheme.mutedForeground)));
}
