import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme.dart';

class AddUtangScreen extends StatefulWidget {
  const AddUtangScreen({super.key});

  @override
  State<AddUtangScreen> createState() => _AddUtangScreenState();
}

class _AddUtangScreenState extends State<AddUtangScreen> {
  final _nameCtrl   = TextEditingController();
  final _phoneCtrl  = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _itemsCtrl  = TextEditingController();
  DateTime _dueDate = DateTime.now().add(const Duration(days: 7));
  Customer? _selectedCustomer;
  bool _newCustomer = false;
  bool _saving      = false;

  final _quickAmounts = [100, 200, 500, 1000];

  @override
  void dispose() {
    _nameCtrl.dispose(); _phoneCtrl.dispose();
    _amountCtrl.dispose(); _itemsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(primary: AppTheme.primary)),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  String _fmt(DateTime d) {
    const m = ['Jan','Feb','Mar','Apr','May','Jun',
                'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${m[d.month-1]} ${d.day}, ${d.year}';
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountCtrl.text);
    if (amount == null || amount <= 0) {
      _snack('Please enter a valid amount.'); return;
    }
    setState(() => _saving = true);
    final provider = context.read<AppProvider>();
    final db = DatabaseHelper.instance;
    try {
      int customerId;
      if (_newCustomer) {
        if (_nameCtrl.text.trim().isEmpty) { _snack('Enter a customer name.'); return; }
        final newCust = Customer(
          name: _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
          totalUtang: 0, status: 'pending',
          dueDate: _fmt(_dueDate), lastPurchase: _fmt(DateTime.now()),
          joinDate: _fmt(DateTime.now()),
        );
        customerId = await db.insertCustomer(newCust);
        await provider.loadCustomers();
      } else {
        if (_selectedCustomer == null) { _snack('Please select a customer.'); return; }
        customerId = _selectedCustomer!.id;
      }
      final record = UtangRecord(
        customerId: customerId, amount: amount,
        itemsDescription: _itemsCtrl.text.trim().isEmpty ? null : _itemsCtrl.text.trim(),
        dueDate: _fmt(_dueDate), createdAt: DateTime.now().toIso8601String(),
      );
      try {
        await provider.addUtangRecord(record);
      } on UtangLimitExceededException catch (e) {
        if (mounted) setState(() => _saving = false);
        final override = await _confirmOverLimit(e);
        if (override != true) return;
        await provider.addUtangRecord(record, allowOverLimit: true);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Utang record saved!'), backgroundColor: Colors.green));
        context.pop();
      }
    } catch (e) {
      _snack('Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool?> _confirmOverLimit(UtangLimitExceededException e) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Utang Limit Exceeded'),
        content: Text(
            'This customer\'s credit limit is ₱${e.limit.toStringAsFixed(2)}. '
            'This record would bring their total to ₱${e.attemptedTotal.toStringAsFixed(2)}.\n\n'
            'Add it anyway?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.destructive),
            child: const Text('Add Anyway'),
          ),
        ],
      ),
    );
  }

  void _snack(String msg) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) => Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
          title: const Text('Add Utang Record'), elevation: 1,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Customer picker
            _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Customer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Row(children: [
                  const Text('New?', style: TextStyle(fontSize: 13, color: AppTheme.mutedForeground)),
                  Switch(value: _newCustomer,
                    onChanged: (v) => setState(() { _newCustomer = v; _selectedCustomer = null; }),
                    activeColor: AppTheme.primary),
                ]),
              ]),
              const SizedBox(height: 10),
              if (_newCustomer) ...[
                TextField(controller: _nameCtrl,
                    decoration: const InputDecoration(hintText: 'Customer name *',
                        prefixIcon: Icon(Icons.person_outline))),
                const SizedBox(height: 10),
                TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(hintText: '09XX-XXX-XXXX (optional)',
                        prefixIcon: Icon(Icons.phone_outlined))),
              ] else
                DropdownButtonFormField<Customer>(
                  value: _selectedCustomer,
                  hint: const Text('Select customer'),
                  isExpanded: true,
                  decoration: InputDecoration(filled: true, fillColor: AppTheme.inputBackground,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none)),
                  items: provider.customers.map((c) =>
                    DropdownMenuItem(value: c, child: Text(c.name, overflow: TextOverflow.ellipsis))
                  ).toList(),
                  onChanged: (v) => setState(() => _selectedCustomer = v),
                ),
            ])),
            const SizedBox(height: 12),

            _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Label('Amount (₱) *'),
              TextField(controller: _amountCtrl, onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(hintText: '0.00', prefixText: '₱ ')),
              const SizedBox(height: 14),
              _Label('Items / Description (optional)'),
              TextField(controller: _itemsCtrl,
                  decoration: const InputDecoration(hintText: 'e.g., 2x Coke, 1x Lucky Me')),
              const SizedBox(height: 14),
              _Label('Due Date'),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(color: AppTheme.inputBackground,
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    const Icon(Icons.calendar_today_outlined, size: 20, color: AppTheme.mutedForeground),
                    const SizedBox(width: 10),
                    Text(_fmt(_dueDate), style: const TextStyle(fontSize: 15)),
                  ]),
                ),
              ),
            ])),
            const SizedBox(height: 14),

            _Label('Quick Amount'),
            const SizedBox(height: 8),
            Row(children: _quickAmounts.map((a) => Expanded(child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => _amountCtrl.text = '$a'),
                child: Container(height: 44, alignment: Alignment.center,
                  decoration: BoxDecoration(border: Border.all(color: AppTheme.border),
                      borderRadius: BorderRadius.circular(10)),
                  child: Text('₱$a', style: const TextStyle(fontWeight: FontWeight.w500))),
              )))).toList()),
            const SizedBox(height: 14),

            // Summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFFF5F3FF),
                  borderRadius: BorderRadius.circular(16)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Summary', style: TextStyle(color: Color(0xFF4C1D95),
                    fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 10),
                _SumRow('Customer:', _newCustomer
                    ? (_nameCtrl.text.isEmpty ? 'Not set' : _nameCtrl.text)
                    : (_selectedCustomer?.name ?? 'Not selected')),
                _SumRow('Amount:', _amountCtrl.text.isEmpty ? '₱0.00' : '₱${_amountCtrl.text}'),
                _SumRow('Due Date:', _fmt(_dueDate)),
              ]),
            ),
            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: _saving ? null : _submit,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_rounded),
              label: Text(_saving ? 'Saving...' : 'Save Utang Record'),
            ),
            const SizedBox(height: 16),
          ]),
        ),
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
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0,2))]),
    child: child);
}

class _Label extends StatelessWidget {
  final String t;
  const _Label(this.t);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)));
}

class _SumRow extends StatelessWidget {
  final String l, v;
  const _SumRow(this.l, this.v);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(l, style: const TextStyle(color: Color(0xFF7C3AED), fontSize: 13)),
      Flexible(child: Text(v, style: const TextStyle(color: Color(0xFF4C1D95),
          fontWeight: FontWeight.w500, fontSize: 13), overflow: TextOverflow.ellipsis)),
    ]));
}
