import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../widgets/bottom_nav.dart';
import '../theme.dart';

/// Tracks e-load (prepaid mobile credit) resale and GCash cash-in/cash-out —
/// a real, frequent revenue line for sari-sari stores that a generic POS
/// app has no concept of.
class EloadScreen extends StatefulWidget {
  const EloadScreen({super.key});

  @override
  State<EloadScreen> createState() => _EloadScreenState();
}

class _EloadScreenState extends State<EloadScreen> {
  List<EloadSale> _sales = [];
  bool _loading = true;
  final _amountCtrl = TextEditingController();
  final _commissionCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  EloadType _type = EloadType.load;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _commissionCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  String _todayLabel() {
    final now = DateTime.now();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final provider = context.read<AppProvider>();
    final sales = await provider.getEloadSales(date: _todayLabel());
    setState(() {
      _sales = sales;
      _loading = false;
    });
  }

  double get _todayTotal => _sales.fold(0, (s, e) => s + e.amount);
  double get _todayCommission => _sales.fold(0, (s, e) => s + e.commission);

  String _typeHint(EloadType type) {
    switch (type) {
      case EloadType.load:
        return 'Customer pays you cash → you send them mobile load. Cash comes into your drawer.';
      case EloadType.gcashCashIn:
        return 'Customer gives you cash → their GCash balance goes up. Cash comes into your drawer.';
      case EloadType.gcashCashOut:
        return "Customer's GCash balance goes down → you give them cash. Cash leaves your drawer.";
      case EloadType.other:
        return 'Logged as cash coming into your drawer.';
    }
  }

  void _showAddDialog() {
    _amountCtrl.clear();
    _commissionCtrl.clear();
    _nameCtrl.clear();
    _type = EloadType.load;
    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Log Transaction'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<EloadType>(
                value: _type,
                decoration: const InputDecoration(labelText: 'Type'),
                items: EloadType.values
                    .map((t) => DropdownMenuItem(
                        value: t, child: Text(eloadTypeLabel(t))))
                    .toList(),
                onChanged: (v) =>
                    setDialogState(() => _type = v ?? EloadType.load),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                    color: AppTheme.inputBackground,
                    borderRadius: BorderRadius.circular(8)),
                child: Text(_typeHint(_type),
                    style: const TextStyle(
                        fontSize: 11.5, color: AppTheme.mutedForeground)),
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Customer name (optional)')),
              const SizedBox(height: 10),
              TextField(
                  controller: _amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                      labelText: 'Amount (₱)',
                      prefixText: '₱ ',
                      helperText: _type == EloadType.gcashCashOut
                          ? 'Cash you hand to the customer'
                          : 'Cash the customer gives you')),
              const SizedBox(height: 10),
              TextField(
                  controller: _commissionCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Your Commission (₱)',
                      prefixText: '₱ ',
                      helperText:
                          'Service fee you earn from this transaction')),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(_amountCtrl.text);
                if (amount == null || amount <= 0) return;
                final commission = double.tryParse(_commissionCtrl.text) ?? 0;
                Navigator.pop(dialogCtx);
                await context.read<AppProvider>().addEloadSale(EloadSale(
                      type: eloadTypeToString(_type),
                      customerName: _nameCtrl.text.trim().isEmpty
                          ? null
                          : _nameCtrl.text.trim(),
                      amount: amount,
                      commission: commission,
                      date: _todayLabel(),
                      createdAt: DateTime.now().toIso8601String(),
                    ));
                await _load();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: CustomScrollView(slivers: [
              SliverAppBar(
                pinned: true,
                automaticallyImplyLeading: false,
                title: const Text('E-Load & GCash'),
                elevation: 1,
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
              ),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                    delegate: SliverChildListDelegate([
                  Row(children: [
                    Expanded(
                        child: _StatCard(
                            label: "Today's Volume",
                            value: '₱${_todayTotal.toStringAsFixed(2)}',
                            color: AppTheme.primary)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _StatCard(
                            label: 'Commission Earned',
                            value: '₱${_todayCommission.toStringAsFixed(2)}',
                            color: Colors.green)),
                  ]),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _showAddDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Log E-Load / GCash Transaction'),
                  ),
                  const SizedBox(height: 16),
                  const Text("Today's Transactions",
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  if (_loading)
                    const Center(
                        child: Padding(
                            padding: EdgeInsets.all(32),
                            child: CircularProgressIndicator()))
                  else if (_sales.isEmpty)
                    const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                            child: Text('No transactions logged today.',
                                style: TextStyle(
                                    color: AppTheme.mutedForeground))))
                  else
                    ..._sales.map((s) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                              color: AppTheme.cardColor(context),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: AppTheme.cardShadow(context)),
                          child: Row(children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                  color: AppTheme.primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10)),
                              child: Icon(
                                  s.eloadType == EloadType.load
                                      ? Icons.phone_android_rounded
                                      : Icons.account_balance_wallet_rounded,
                                  color: AppTheme.primary,
                                  size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(eloadTypeLabel(s.eloadType),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14)),
                                  if (s.customerName != null)
                                    Text(s.customerName!,
                                        style: const TextStyle(
                                            color: AppTheme.mutedForeground,
                                            fontSize: 12)),
                                ])),
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('₱${s.amount.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  if (s.commission > 0)
                                    Text(
                                        '+₱${s.commission.toStringAsFixed(2)} fee',
                                        style: const TextStyle(
                                            color: Colors.green, fontSize: 11)),
                                ]),
                          ]),
                        )),
                ])),
              ),
            ]),
          ),
        ),
        const BottomNav(),
      ]),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final Color color;
  const _StatCard(
      {required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppTheme.cardShadow(context)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(
                  color: AppTheme.mutedForeground, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 18, fontWeight: FontWeight.bold)),
        ]),
      );
}
