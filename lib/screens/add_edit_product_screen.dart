import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../utils/image_utils.dart';
import '../widgets/product_avatar.dart';
import '../theme.dart';

class AddEditProductScreen extends StatefulWidget {
  final int? productId;
  const AddEditProductScreen({super.key, this.productId});

  @override
  State<AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends State<AddEditProductScreen> {
  final _nameCtrl   = TextEditingController();
  final _priceCtrl  = TextEditingController();
  final _stockCtrl  = TextEditingController();
  final _threshCtrl = TextEditingController(text: '20');
  final _costCtrl   = TextEditingController();
  final _piecesPerPackCtrl = TextEditingController(text: '1');
  final _piecePriceCtrl    = TextEditingController();
  String? _category;
  String _emoji = '📦';
  String? _imagePath;
  bool _imageChanged = false;
  bool _isFavorite = false;
  bool _isTingi = false;
  bool _advancedExpanded = false;
  bool _saving = false;
  bool _loaded = false;

  bool get _isEdit => widget.productId != null;

  final _categories = ['Drinks', 'Snacks', 'Noodles', 'Canned', 'Toiletries', 'Other'];
  final _emojis = ['📦','🥤','🍜','🍪','🥫','🧼','🧃','🍫','🍬','🛒','🥚','🍞'];

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _loadExisting();
    } else {
      setState(() => _loaded = true);
    }
  }

  void _loadExisting() {
    final provider = context.read<AppProvider>();
    final matches = provider.products.where((p) => p.id == widget.productId);
    if (matches.isNotEmpty) {
      final p = matches.first;
      _nameCtrl.text   = p.name;
      _priceCtrl.text  = p.price.toStringAsFixed(2);
      _stockCtrl.text  = '${p.stock}';
      _threshCtrl.text = '${p.lowStockThreshold}';
      _category   = p.category;
      _emoji      = p.emoji;
      _isFavorite = p.isFavorite;
      _costCtrl.text = p.costPrice > 0 ? p.costPrice.toStringAsFixed(2) : '';
      _isTingi = p.isTingi;
      _piecesPerPackCtrl.text = '${p.piecesPerPack}';
      _piecePriceCtrl.text = p.piecePrice > 0 ? p.piecePrice.toStringAsFixed(2) : '';
      _imagePath = p.imagePath;
      _advancedExpanded = p.costPrice > 0 || p.isTingi || p.imagePath != null ||
          p.lowStockThreshold != 20 || p.isFavorite;
    }
    setState(() => _loaded = true);
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _priceCtrl.dispose();
    _stockCtrl.dispose(); _threshCtrl.dispose();
    _costCtrl.dispose(); _piecesPerPackCtrl.dispose(); _piecePriceCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _pickImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined, color: AppTheme.primary),
            title: const Text('Take Photo'),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: AppTheme.primary),
            title: const Text('Choose from Gallery'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
          if (_imagePath != null)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppTheme.destructive),
              title: const Text('Remove Photo', style: TextStyle(color: AppTheme.destructive)),
              onTap: () => Navigator.pop(context, null),
            ),
        ]),
      ),
    );
    if (source == null) {
      if (_imagePath != null) {
        setState(() { _imagePath = null; _imageChanged = true; });
      }
      return;
    }
    try {
      final savedPath = await ImageUtils.pickAndPersist(source);
      if (savedPath != null) {
        setState(() { _imagePath = savedPath; _imageChanged = true; });
      }
    } catch (e) {
      _snack('Could not access camera/gallery: $e');
    }
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty) { _snack('Product name is required.'); return; }
    final price = double.tryParse(_priceCtrl.text);
    if (price == null || price <= 0) { _snack('Enter a valid price.'); return; }
    final stock = int.tryParse(_stockCtrl.text);
    if (stock == null || stock < 0) { _snack('Enter a valid stock quantity.'); return; }
    if (_category == null) { _snack('Please select a category.'); return; }
    final costPrice = _costCtrl.text.trim().isEmpty ? 0.0 : double.tryParse(_costCtrl.text);
    if (costPrice == null || costPrice < 0) { _snack('Enter a valid cost price.'); return; }
    int piecesPerPack = 1;
    double piecePrice = 0;
    if (_isTingi) {
      piecesPerPack = int.tryParse(_piecesPerPackCtrl.text) ?? 0;
      piecePrice = double.tryParse(_piecePriceCtrl.text) ?? 0;
      if (piecesPerPack < 2) { _snack('Pieces per pack must be 2 or more for tingi selling.'); return; }
      if (piecePrice <= 0) { _snack('Enter a valid per-piece price.'); return; }
    }

    setState(() => _saving = true);
    try {
      final provider = context.read<AppProvider>();
      final previousImagePath = _isEdit
          ? (provider.products.where((p) => p.id == widget.productId).isNotEmpty
              ? provider.products.firstWhere((p) => p.id == widget.productId).imagePath
              : null)
          : null;
      final product = Product(
        id: widget.productId ?? 0,
        name: _nameCtrl.text.trim(),
        price: price,
        emoji: _emoji,
        category: _category!,
        stock: stock,
        lowStockThreshold: int.tryParse(_threshCtrl.text) ?? 20,
        isFavorite: _isFavorite,
        costPrice: costPrice,
        isTingi: _isTingi,
        piecesPerPack: _isTingi ? piecesPerPack : 1,
        piecePrice: _isTingi ? piecePrice : 0,
        imagePath: _imagePath,
      );
      if (_isEdit) {
        await provider.updateProduct(product);
      } else {
        await provider.addProduct(product);
      }
      // Clean up the old photo file if it was replaced or removed.
      if (_imageChanged && previousImagePath != null && previousImagePath != _imagePath) {
        await ImageUtils.deleteIfExists(previousImagePath);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(_isEdit ? 'Product updated!' : 'Product added!'),
            backgroundColor: Colors.green));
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
    if (!_loaded) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: Text(_isEdit ? 'Edit Product' : 'Add New Product'),
        elevation: 1,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          // Essentials — the 4 fields someone restocking quickly between
          // customers actually needs to fill in every time.
          _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _Lbl('Product Name *'),
            TextField(controller: _nameCtrl,
                decoration: const InputDecoration(hintText: 'e.g., Coke 1L')),
            const SizedBox(height: 14),
            _Lbl('Category *'),
            DropdownButtonFormField<String>(
              value: _category,
              hint: const Text('Select category'),
              decoration: InputDecoration(
                filled: true, fillColor: AppTheme.inputBackground,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
              items: _categories.map((c) =>
                  DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _category = v),
            ),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _Lbl('Price (₱) *'),
                TextField(controller: _priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(hintText: '0.00')),
              ])),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _Lbl('Stock Qty *'),
                TextField(controller: _stockCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: '0')),
              ])),
            ]),
          ])),
          const SizedBox(height: 12),

          // Everything else — photo, icon, threshold, favorite, cost,
          // tingi — collapsed by default so the common "just restock this"
          // path isn't a long, undifferentiated scroll every time.
          Material(
            color: AppTheme.cardColor(context),
            borderRadius: BorderRadius.circular(16),
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                initiallyExpanded: _advancedExpanded,
                onExpansionChanged: (v) => setState(() => _advancedExpanded = v),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                title: const Text('Photo, Cost & More Options',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: const Text('Photo, icon, cost price, per-piece selling, favorite, low-stock alert',
                    style: TextStyle(color: AppTheme.mutedForeground, fontSize: 12)),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(children: [
                      // Product photo
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Product Photo',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        const SizedBox(height: 2),
                        const Text('Optional — falls back to the icon below if not set',
                            style: TextStyle(color: AppTheme.mutedForeground, fontSize: 12)),
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: _pickImage,
                          child: Container(
                            width: 96, height: 96,
                            decoration: BoxDecoration(
                                color: AppTheme.inputBackground,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppTheme.border)),
                            child: _imagePath != null
                                ? ProductAvatar(imagePath: _imagePath, emoji: _emoji, category: _category, size: 96, emojiFontSize: 40)
                                : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                    const Icon(Icons.add_a_photo_outlined,
                                        color: AppTheme.mutedForeground, size: 28),
                                    const SizedBox(height: 4),
                                    Text('Add Photo',
                                        style: TextStyle(color: AppTheme.mutedForeground, fontSize: 11)),
                                  ]),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 20),
                      const Divider(height: 1),
                      const SizedBox(height: 16),

                      // Emoji picker
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Product Icon',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8, runSpacing: 8,
                          children: _emojis.map((e) => GestureDetector(
                            onTap: () => setState(() => _emoji = e),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 48, height: 48,
                              decoration: BoxDecoration(
                                color: _emoji == e
                                    ? AppTheme.primary.withOpacity(0.12)
                                    : AppTheme.inputBackground,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: _emoji == e ? AppTheme.primary : Colors.transparent, width: 2)),
                              child: Center(child: Text(e, style: const TextStyle(fontSize: 24)))),
                          )).toList(),
                        ),
                      ]),
                      const SizedBox(height: 20),
                      const Divider(height: 1),
                      const SizedBox(height: 16),

                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _Lbl('Low Stock Alert Threshold'),
                        TextField(controller: _threshCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                hintText: '20',
                                helperText: 'Show warning when stock drops below this')),
                      ]),
                      const SizedBox(height: 14),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Mark as Favorite',
                              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          Text('Shows in POS quick access',
                              style: TextStyle(color: AppTheme.mutedForeground, fontSize: 12)),
                        ])),
                        Switch(value: _isFavorite,
                            onChanged: (v) => setState(() => _isFavorite = v),
                            activeColor: AppTheme.primary),
                      ]),
                      const SizedBox(height: 14),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _Lbl('Cost Price (₱)'),
                        TextField(controller: _costCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                                hintText: '0.00',
                                helperText: 'What you paid — used to calculate profit margin')),
                      ]),
                      const SizedBox(height: 20),
                      const Divider(height: 1),
                      const SizedBox(height: 16),

                      // Tingi (per-piece) selling
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Sell by Piece (Tingi)',
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                            Text('Lets customers buy single sticks/sachets/pieces',
                                style: TextStyle(color: AppTheme.mutedForeground, fontSize: 12)),
                          ])),
                          Switch(value: _isTingi,
                              onChanged: (v) => setState(() => _isTingi = v),
                              activeColor: AppTheme.primary),
                        ]),
                        if (_isTingi) ...[
                          const SizedBox(height: 14),
                          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              _Lbl('Pieces per Pack *'),
                              TextField(controller: _piecesPerPackCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(hintText: 'e.g., 20')),
                            ])),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              _Lbl('Price per Piece (₱) *'),
                              TextField(controller: _piecePriceCtrl,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  decoration: const InputDecoration(hintText: '0.00')),
                            ])),
                          ]),
                        ],
                      ]),
                    ]),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          ElevatedButton.icon(
            onPressed: _saving ? null : _submit,
            icon: _saving
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.save_rounded),
            label: Text(_saving ? 'Saving...'
                : (_isEdit ? 'Update Product' : 'Add Product')),
          ),
          const SizedBox(height: 16),
        ]),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity, padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppTheme.cardColor(context), borderRadius: BorderRadius.circular(16),
      boxShadow: AppTheme.cardShadow(context)),
    child: child);
}

class _Lbl extends StatelessWidget {
  final String t;
  const _Lbl(this.t);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)));
}
