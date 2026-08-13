import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../widgets/bottom_nav.dart';
import '../theme.dart';

/// End-of-day cash drawer reconciliation: expected cash (from recorded sales
/// and e-load/GCash transactions) vs. what's actually counted in the drawer,
/// so shortages get caught the same day instead of becoming a mystery later.
class CashCountScreen extends StatefulWidget {
  const CashCountScreen({super.key});

  @override
  State<CashCountScreen> createState() => _CashCountScreenState();
}

class _CashCountScreenState extends State<CashCountScreen> {
  double _expected = 0;
  bool _loading = true;
  List<CashCount> _history = [];
  final _actualCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _actualCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final provider = context.read<AppProvider>();
    final expected = await provider.getExpectedCashForToday();
    final history = await provider.getCashCounts();
    setState(() {
      _expected = expected;
      _history = history;
      _loading = false;
    });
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

  Future<void> _submit() async {
    final actual = double.tryParse(_actualCtrl.text);
    if (actual == null || actual < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter the actual cash counted.')));
      return;
    }
    final count = CashCount(
      date: _todayLabel(),
      expectedCash: _expected,
      actualCash: actual,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      createdAt: DateTime.now().toIso8601String(),
    );
    await context.read<AppProvider>().addCashCount(count);
    _actualCtrl.clear();
    _notesCtrl.clear();
    await _load();
    if (mounted) {
      final diff = count.difference;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(diff == 0
            ? 'Drawer balanced perfectly!'
            : diff > 0
                ? 'Recorded: ₱${diff.toStringAsFixed(2)} over.'
                : 'Recorded: ₱${(-diff).toStringAsFixed(2)} short.'),
        backgroundColor: diff < 0 ? AppTheme.destructive : Colors.green,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final actual = double.tryParse(_actualCtrl.text);
    final diff = actual != null ? actual - _expected : null;

    return Scaffold(
      body: Column(children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SafeArea(
                  bottom: false,
                  child: const Text('Cash Drawer Reconciliation',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 4),
                const Text("Count today's cash before closing up.",
                    style: TextStyle(
                        color: AppTheme.mutedForeground, fontSize: 13)),
                const SizedBox(height: 16),
                if (_loading)
                  const Center(
                      child: Padding(
                          padding: EdgeInsets.all(32),
                          child: CircularProgressIndicator()))
                else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: const Color(0xFFF5F3FF),
                        borderRadius: BorderRadius.circular(16)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Expected Cash',
                              style: TextStyle(
                                  color: Color(0xFF4C1D95),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text('₱${_expected.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF4C1D95))),
                          const SizedBox(height: 2),
                          const Text(
                              "Based on today's cash sales and GCash/e-load activity",
                              style: TextStyle(
                                  color: Color(0xFF7C3AED), fontSize: 11)),
                        ]),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: AppTheme.cardColor(context),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: AppTheme.cardShadow(context)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Actual Cash Counted',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 14)),
                          const SizedBox(height: 8),
                          TextField(
                              controller: _actualCtrl,
                              onChanged: (_) => setState(() {}),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                  hintText: '0.00', prefixText: '₱ ')),
                          const SizedBox(height: 12),
                          const Text('Notes (optional)',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 14)),
                          const SizedBox(height: 8),
                          TextField(
                              controller: _notesCtrl,
                              decoration: const InputDecoration(
                                  hintText:
                                      'e.g., ₱20 missing, will check tomorrow')),
                          if (diff != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                  color: diff == 0
                                      ? const Color(0xFFF0FDF4)
                                      : diff > 0
                                          ? const Color(0xFFEFF6FF)
                                          : const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(12)),
                              child: Text(
                                  diff == 0
                                      ? 'Balanced ✓'
                                      : diff > 0
                                          ? 'Over by ₱${diff.toStringAsFixed(2)}'
                                          : 'Short by ₱${(-diff).toStringAsFixed(2)}',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: diff == 0
                                          ? Colors.green
                                          : diff > 0
                                              ? Colors.blue
                                              : AppTheme.destructive)),
                            ),
                          ],
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: _submit,
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text('Record Count'),
                          ),
                        ]),
                  ),
                  const SizedBox(height: 16),
                  const Text('Recent Counts',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_history.isEmpty)
                    const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                            child: Text('No counts recorded yet.',
                                style: TextStyle(
                                    color: AppTheme.mutedForeground))))
                  else
                    ..._history.take(10).map((h) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: AppTheme.cardColor(context),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: AppTheme.cardShadow(context)),
                          child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(h.date,
                                    style: const TextStyle(fontSize: 13)),
                                Text(
                                    h.difference == 0
                                        ? 'Balanced'
                                        : h.difference > 0
                                            ? '+₱${h.difference.toStringAsFixed(2)}'
                                            : '-₱${(-h.difference).toStringAsFixed(2)}',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: h.difference == 0
                                            ? Colors.green
                                            : h.difference > 0
                                                ? Colors.blue
                                                : AppTheme.destructive)),
                              ]),
                        )),
                ],
              ],
            ),
          ),
        ),
        const BottomNav(),
      ]),
    );
  }
}
