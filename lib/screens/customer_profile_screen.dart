import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme.dart';

class CustomerProfileScreen extends StatefulWidget {
  final int customerId;
  const CustomerProfileScreen({super.key, required this.customerId});

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  Customer? _customer;
  List<UtangRecord> _utangRecords = [];
  List<UtangPayment> _payments = [];
  bool _loading = true;
  final _paymentCtrl = TextEditingController();
  final _limitCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _paymentCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final provider = context.read<AppProvider>();
    final customer = await provider.getCustomerById(widget.customerId);
    final records = await provider.getUtangRecords(widget.customerId);
    final payments = await provider.getUtangPayments(widget.customerId);
    setState(() {
      _customer = customer;
      _utangRecords = records;
      _payments = payments;
      _loading = false;
    });
  }

  Future<void> _sendReminder(Customer c) async {
    if (c.phone == null || c.phone!.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No phone number on file for this customer.')));
      return;
    }
    final message = 'Hi ${c.name}, paalala lang po na may utang po kayo na '
        '₱${c.totalUtang.toStringAsFixed(2)}, due ${c.dueDate}. Salamat po! — Sari-Sari Store';
    final phone = c.phone!.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri(scheme: 'sms', path: phone, queryParameters: {'body': message});
    try {
      final launched = await launchUrl(uri);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open messaging app.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open messaging app.')));
      }
    }
  }

  void _showLimitDialog(Customer c) {
    _limitCtrl.text = c.utangLimit > 0 ? c.utangLimit.toStringAsFixed(2) : '';
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Set Utang Limit'),
        content: TextField(
          controller: _limitCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Credit limit (₱, 0 = no limit)',
            prefixText: '₱ ',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final limit = double.tryParse(_limitCtrl.text) ?? 0;
              Navigator.pop(context);
              final provider = context.read<AppProvider>();
              final updated = Customer(
                id: c.id, name: c.name, phone: c.phone, totalUtang: c.totalUtang,
                status: c.status, dueDate: c.dueDate, lastPurchase: c.lastPurchase,
                joinDate: c.joinDate, utangLimit: limit,
              );
              await provider.updateCustomer(updated);
              await _loadData();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showEditCustomerDialog(Customer c) {
    final nameCtrl = TextEditingController(text: c.name);
    final phoneCtrl = TextEditingController(text: c.phone ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Edit Customer'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 10),
          TextField(controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone (optional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(context);
              final updated = Customer(
                id: c.id, name: name,
                phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                totalUtang: c.totalUtang, status: c.status, dueDate: c.dueDate,
                lastPurchase: c.lastPurchase, joinDate: c.joinDate, utangLimit: c.utangLimit,
              );
              await context.read<AppProvider>().updateCustomer(updated);
              await _loadData();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Customer updated!'), backgroundColor: Colors.green));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCustomer(Customer c) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Customer'),
        content: Text(c.totalUtang > 0
            ? 'Delete "${c.name}"? They still have ₱${c.totalUtang.toStringAsFixed(2)} in utang. '
              'Their records will be permanently removed.'
            : 'Delete "${c.name}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<AppProvider>().deleteCustomer(c.id);
              if (mounted) {
                context.pop();
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('"${c.name}" deleted'), backgroundColor: Colors.red));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.destructive),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showPaymentDialog() {
    _paymentCtrl.clear();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Record Payment'),
        content: TextField(
          controller: _paymentCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Amount (₱)',
            prefixText: '₱ ',
            helperText: 'Partial payments are OK — this adds to their payment history',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(_paymentCtrl.text);
              if (amount == null || amount <= 0) return;
              Navigator.pop(context);
              await context.read<AppProvider>().recordPayment(widget.customerId, amount);
              await _loadData();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Payment of ₱${amount.toStringAsFixed(2)} recorded!')),
                );
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_customer == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Customer Not Found')),
        body: const Center(child: Text('Customer not found.')),
      );
    }

    final c = _customer!;
    final statusColor = c.utangStatus == UtangStatus.overdue
        ? Colors.red
        : c.utangStatus == UtangStatus.paid
            ? Colors.green
            : Colors.amber[700]!;
    final statusLabel = c.utangStatus == UtangStatus.overdue
        ? 'Overdue'
        : c.utangStatus == UtangStatus.paid
            ? 'Paid'
            : 'Pending';

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // Header
              Container(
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
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.arrow_back, color: Colors.white),
                              onPressed: () => context.pop(),
                            ),
                            Row(children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, color: Colors.white),
                                tooltip: 'Edit customer',
                                onPressed: () => _showEditCustomerDialog(c),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.white),
                                tooltip: 'Delete customer',
                                onPressed: () => _confirmDeleteCustomer(c),
                              ),
                            ]),
                          ],
                        ),
                        const CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.white,
                          child: Text('👤', style: TextStyle(fontSize: 36)),
                        ),
                        const SizedBox(height: 12),
                        Text(c.name,
                            style: const TextStyle(color: Colors.white,
                                fontSize: 22, fontWeight: FontWeight.bold)),
                        if (c.phone != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.phone_outlined, size: 14, color: Colors.white70),
                              const SizedBox(width: 4),
                              Text(c.phone!,
                                  style: const TextStyle(color: Colors.white70, fontSize: 14)),
                            ],
                          ),
                        ],
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Total Utang',
                                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: statusColor.withOpacity(0.2),
                                      border: Border.all(color: statusColor.withOpacity(0.5)),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(statusLabel,
                                        style: TextStyle(color: statusColor,
                                            fontSize: 12, fontWeight: FontWeight.w600)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text('₱${c.totalUtang.toStringAsFixed(2)}',
                                  style: const TextStyle(color: Colors.white,
                                      fontSize: 28, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Row(children: [
                                const Icon(Icons.calendar_today_rounded,
                                    size: 13, color: Colors.white60),
                                const SizedBox(width: 4),
                                Text('Due: ${c.dueDate}',
                                    style: const TextStyle(color: Colors.white60, fontSize: 12)),
                              ]),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Quick actions
                    Row(children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: c.totalUtang > 0 ? _showPaymentDialog : null,
                          icon: const Icon(Icons.account_balance_wallet),
                          label: const Text('Record Payment'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              minimumSize: const Size(double.infinity, 52)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.go('/pos'),
                          icon: const Icon(Icons.shopping_bag_outlined),
                          label: const Text('New Purchase'),
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 52),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12))),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _sendReminder(c),
                          icon: const Icon(Icons.sms_outlined),
                          label: const Text('Send Reminder'),
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 48),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12))),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _showLimitDialog(c),
                          icon: const Icon(Icons.speed_outlined),
                          label: const Text('Set Limit'),
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 48),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12))),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 16),

                    // Utang records
                    _Card(
                      title: 'Utang Records',
                      child: _utangRecords.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: Text('No utang records yet.',
                                    style: TextStyle(color: AppTheme.mutedForeground)),
                              ))
                          : Column(
                              children: _utangRecords.map((r) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            r.itemsDescription?.isNotEmpty == true
                                                ? r.itemsDescription!
                                                : 'Utang record',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w500, fontSize: 13),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text('Due: ${r.dueDate}',
                                              style: const TextStyle(
                                                  color: AppTheme.mutedForeground, fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text('₱${r.amount.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.orange)),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: r.isPaid
                                                ? const Color(0xFFF0FDF4)
                                                : const Color(0xFFFFF7ED),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            r.isPaid ? 'Paid' : 'Unpaid',
                                            style: TextStyle(
                                                fontSize: 11,
                                                color: r.isPaid ? Colors.green : Colors.orange),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              )).toList(),
                            ),
                    ),
                    const SizedBox(height: 12),

                    // Payment history ledger
                    _Card(
                      title: 'Payment History',
                      child: _payments.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: Text('No payments recorded yet.',
                                    style: TextStyle(color: AppTheme.mutedForeground)),
                              ))
                          : Column(
                              children: _payments.map((p) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(children: [
                                      const Icon(Icons.check_circle_rounded,
                                          size: 16, color: Colors.green),
                                      const SizedBox(width: 8),
                                      Text(p.date,
                                          style: const TextStyle(
                                              color: AppTheme.mutedForeground, fontSize: 13)),
                                    ]),
                                    Text('₱${p.amount.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold, color: Colors.green)),
                                  ],
                                ),
                              )).toList(),
                            ),
                    ),
                    const SizedBox(height: 12),

                    // Customer info
                    _Card(
                      title: 'Customer Information',
                      child: Column(children: [
                        _InfoRow(label: 'Customer Since', value: c.joinDate),
                        _InfoRow(label: 'Total Records', value: '${_utangRecords.length} records'),
                        _InfoRow(label: 'Contact', value: c.phone ?? 'N/A'),
                        _InfoRow(label: 'Status', value: statusLabel),
                        _InfoRow(label: 'Utang Limit',
                            value: c.utangLimit > 0
                                ? '₱${c.utangLimit.toStringAsFixed(2)}'
                                : 'No limit set'),
                      ]),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String title;
  final Widget child;
  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppTheme.cardColor(context), borderRadius: BorderRadius.circular(16),
      boxShadow: AppTheme.cardShadow(context),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const Divider(height: 16),
      child,
    ]),
  );
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  const _InfoRow({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(color: AppTheme.mutedForeground, fontSize: 13)),
      Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
    ]),
  );
}
