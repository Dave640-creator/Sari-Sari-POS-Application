import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme.dart';

class CheckoutScreen extends StatefulWidget {
  final List<CartItem> cartItems;
  final double totalAmount;

  const CheckoutScreen({super.key, required this.cartItems, required this.totalAmount});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _cashCtrl = TextEditingController();
  bool _showReceipt = false;
  bool _saving = false;
  String _receiptNo = '';

  double get _cash => double.tryParse(_cashCtrl.text) ?? 0;
  double get _change => _cash - widget.totalAmount;

  @override
  void dispose() {
    _cashCtrl.dispose();
    super.dispose();
  }

  Future<void> _complete() async {
    if (_cash < widget.totalAmount) return;
    setState(() => _saving = true);
    try {
      final provider = context.read<AppProvider>();
      await provider.completeTransaction(
        cartItems: widget.cartItems,
        total: widget.totalAmount,
        cashReceived: _cash,
      );
      final now = DateTime.now();
      setState(() {
        _receiptNo = 'RCP-${now.millisecondsSinceEpoch.toString().substring(5)}';
        _showReceipt = true;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _showReceipt ? _buildReceiptView() : _buildCheckoutView();
  }

  Widget _buildCheckoutView() {
    final quickAmounts = [50, 100, 200, 500, 1000];
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: const Text('Checkout'), elevation: 1,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          // Order summary
          _SCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Order Summary',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...widget.cartItems.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(child: Text(
                    '${item.product.name}${item.isPiece ? ' (pc)' : ''} x${item.quantity}',
                    style: const TextStyle(fontSize: 14))),
                Text('₱${item.subtotal.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 14)),
              ]),
            )),
            const Divider(height: 20),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Total Amount',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              Text('₱${widget.totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 16,
                      color: AppTheme.primary, fontWeight: FontWeight.bold)),
            ]),
          ])),
          const SizedBox(height: 12),

          // Payment input
          _SCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Payment Details',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const Text('Cash Received',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            TextField(
              controller: _cashCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(hintText: '0.00', prefixText: '₱ '),
              style: const TextStyle(fontSize: 18),
            ),
            if (_cash > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppTheme.inputBackground,
                    borderRadius: BorderRadius.circular(12)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Change', style: TextStyle(color: AppTheme.mutedForeground)),
                  Text('₱${_change.abs().toStringAsFixed(2)}',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold,
                          color: _change >= 0 ? Colors.green : Colors.red)),
                ]),
              ),
              if (_change < 0)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('Insufficient payment',
                      style: TextStyle(color: Colors.red, fontSize: 13))),
            ],
          ])),
          const SizedBox(height: 12),

          // Quick amounts
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Quick Amount',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ...quickAmounts.map((amt) => _AmtChip(
                  label: '₱$amt',
                  onTap: () => setState(() => _cashCtrl.text = '$amt'))),
              _AmtChip(
                  label: 'Exact Amount', wide: true,
                  onTap: () => setState(
                      () => _cashCtrl.text = widget.totalAmount.toStringAsFixed(2))),
            ]),
          ]),
          const SizedBox(height: 20),

          ElevatedButton.icon(
            onPressed: (_cash >= widget.totalAmount && !_saving) ? _complete : null,
            style: ElevatedButton.styleFrom(
                disabledBackgroundColor: AppTheme.border,
                disabledForegroundColor: AppTheme.mutedForeground),
            icon: _saving
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.check_circle_outline),
            label: Text(_saving ? 'Processing...' : 'Complete Payment'),
          ),
        ]),
      ),
    );
  }

  Widget _buildReceiptView() {
    final now = DateTime.now();
    final months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    final h = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final ampm = now.hour >= 12 ? 'PM' : 'AM';
    final dateStr = '${months[now.month-1]} ${now.day}, ${now.year} $h:${now.minute.toString().padLeft(2,'0')} $ampm';

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SafeArea(
          child: Column(children: [
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                  color: Color(0xFFF0FDF4), shape: BoxShape.circle),
              child: const Icon(Icons.check_circle_rounded, size: 64, color: Colors.green),
            ),
            const SizedBox(height: 16),
            const Text('Payment Successful!',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const Text('Transaction completed',
                style: TextStyle(color: AppTheme.mutedForeground)),
            const SizedBox(height: 20),

            _SCard(child: Column(children: [
              const Text("Aling Maria's Store",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const Text('Barangay San Isidro',
                  style: TextStyle(color: AppTheme.mutedForeground, fontSize: 13)),
              const Text('Tel: 0912-345-6789',
                  style: TextStyle(color: AppTheme.mutedForeground, fontSize: 13)),
              const Padding(padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(color: AppTheme.border)),
              _RRow(label: 'Receipt #', value: _receiptNo),
              _RRow(label: 'Date', value: dateStr),
              const SizedBox(height: 12),
              const Divider(color: AppTheme.border),
              ...widget.cartItems.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Expanded(child: Text(
                      '${item.product.name}${item.isPiece ? ' (pc)' : ''}',
                      style: const TextStyle(fontSize: 13))),
                  Text('x${item.quantity}',
                      style: const TextStyle(fontSize: 13, color: AppTheme.mutedForeground)),
                  const SizedBox(width: 12),
                  Text('₱${item.subtotal.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 13)),
                ]),
              )),
              const Divider(color: AppTheme.border),
              _RRow(label: 'Total', value: '₱${widget.totalAmount.toStringAsFixed(2)}',
                  bold: true, primary: true),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppTheme.inputBackground,
                    borderRadius: BorderRadius.circular(10)),
                child: Column(children: [
                  _RRow(label: 'Cash Received', value: '₱${_cash.toStringAsFixed(2)}'),
                  _RRow(label: 'Change', value: '₱${_change.toStringAsFixed(2)}', green: true),
                ]),
              ),
              const SizedBox(height: 16),
              const Text('Thank you for your purchase!',
                  style: TextStyle(color: AppTheme.mutedForeground, fontSize: 13)),
              const Text('Please come again',
                  style: TextStyle(color: AppTheme.mutedForeground, fontSize: 12)),
            ])),
            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Receipt shared!'))),
              icon: const Icon(Icons.share),
              label: const Text('Share Receipt'),
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: () => context.go('/dashboard'),
              icon: const Icon(Icons.receipt_long),
              label: const Text('Save & New Transaction'),
            ),
            const SizedBox(height: 16),
          ]),
        ),
      ),
    );
  }
}

class _SCard extends StatelessWidget {
  final Widget child;
  const _SCard({required this.child});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity, padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
          blurRadius: 8, offset: const Offset(0, 2))]),
    child: child);
}

class _AmtChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool wide;
  const _AmtChip({required this.label, required this.onTap, this.wide = false});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: wide ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(border: Border.all(color: AppTheme.border),
          borderRadius: BorderRadius.circular(10)),
      child: Text(label, textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w500))));
}

class _RRow extends StatelessWidget {
  final String label, value;
  final bool bold, primary, green;
  const _RRow({required this.label, required this.value,
      this.bold = false, this.primary = false, this.green = false});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(fontSize: 13,
          color: bold ? Colors.black : AppTheme.mutedForeground)),
      Text(value, style: TextStyle(
          fontSize: bold ? 15 : 13,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          color: primary ? AppTheme.primary : green ? Colors.green : Colors.black)),
    ]));
}
