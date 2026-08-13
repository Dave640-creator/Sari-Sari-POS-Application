import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  List<Map<String, dynamic>> _chartData = [];
  List<ProductSalesSummary> _topProducts = [];
  List<ProductSalesSummary> _slowProducts = [];

  Map<String, dynamic>? _insightsData;

  @override
  void initState() {
    super.initState();
    _loadChart();
    _loadProductReports();
    _loadInsights();
  }

  Future<void> _loadInsights() async {
    final data = await context.read<AppProvider>().getSalesInsights();
    setState(() => _insightsData = data);
  }

  Future<void> _loadChart() async {
    final data = await context.read<AppProvider>().db.getWeeklySales();
    setState(() => _chartData = data);
  }

  /// Highest daily sales value with ~20% headroom, so bars never touch the
  /// top of the chart and the scale reflects real numbers instead of a
  /// fixed guess that could clip real sales or look mostly empty.
  double _chartMaxY() {
    if (_chartData.isEmpty) return 100;
    final maxSales = _chartData
        .map((d) => (d['sales'] as num?)?.toDouble() ?? 0.0)
        .fold(0.0, (a, b) => a > b ? a : b);
    if (maxSales <= 0) return 100;
    return maxSales * 1.2;
  }

  Future<void> _loadProductReports() async {
    final provider = context.read<AppProvider>();
    final top = await provider.getTopProducts(limit: 5);
    final slow = await provider.getSlowProducts(limit: 5);
    setState(() {
      _topProducts = top;
      _slowProducts = slow;
    });
  }


  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final stats = provider.dashboardStats;
        final todaySales = (stats['todaySales'] as double? ?? 0.0);

        return Scaffold(
          body: SingleChildScrollView(
            child: Column(children: [
              // Header
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: [AppTheme.primary, AppTheme.primaryDark]),
                  borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(28), bottomRight: Radius.circular(28))),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => context.go('/dashboard')),
                        const Text('Analytics',
                            style: TextStyle(color: Colors.white, fontSize: 20,
                                fontWeight: FontWeight.bold)),
                      ]),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.white24,
                            borderRadius: BorderRadius.circular(16)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Total Revenue (This Week)',
                              style: TextStyle(color: Colors.white70, fontSize: 13)),
                          Text('₱${(_insightsData?['thisWeek'] as double? ?? 0.0).toStringAsFixed(2)}',
                              style: TextStyle(color: Colors.white, fontSize: 30,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Row(children: [
                            const Icon(Icons.trending_up, color: Colors.white70, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              todaySales > 0
                                  ? "Today's sales: ₱${todaySales.toStringAsFixed(2)}"
                                  : 'No sales recorded today',
                              style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          ]),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // Bar chart
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: AppTheme.cardColor(context),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: AppTheme.cardShadow(context)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Sales Overview',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 200,
                        child: _chartData.isEmpty
                            ? const Center(child: CircularProgressIndicator())
                            : BarChart(BarChartData(
                                alignment: BarChartAlignment.spaceAround,
                                // Scales to the real data instead of a fixed
                                // ceiling that either clips real sales or
                                // leaves the chart looking mostly empty.
                                maxY: _chartMaxY(),
                                barTouchData: BarTouchData(
                                  touchTooltipData: BarTouchTooltipData(
                                    getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
                                      '₱${rod.toY.toStringAsFixed(0)}',
                                      const TextStyle(color: Colors.white,
                                          fontWeight: FontWeight.bold)))),
                                titlesData: FlTitlesData(
                                  leftTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false)),
                                  topTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false)),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (v, _) => Text(
                                        _chartData[v.toInt()]['day'] as String,
                                        style: const TextStyle(
                                            color: AppTheme.mutedForeground, fontSize: 11)))),
                                ),
                                gridData: FlGridData(
                                  show: true, drawVerticalLine: false,
                                  getDrawingHorizontalLine: (_) =>
                                      const FlLine(color: AppTheme.border, strokeWidth: 1)),
                                borderData: FlBorderData(show: false),
                                barGroups: _chartData.asMap().entries.map((e) =>
                                  BarChartGroupData(x: e.key, barRods: [
                                    BarChartRodData(
                                      toY: (e.value['sales'] as num).toDouble(),
                                      color: AppTheme.primary, width: 22,
                                      borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(6))),
                                  ])).toList(),
                              )),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 16),

                  // Key insights — computed from real transaction data
                  const Text('Key Insights',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  if (_insightsData == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...(() {
                    final data = _insightsData!;
                    final todayVsYesterday = data['todayVsYesterdayPct'] as double;
                    final weekVsWeek = data['weekVsWeekPct'] as double;
                    final avgTx = data['avgTransaction'] as double;
                    final txCount = data['transactionCount'] as int;

                    final rows = [
                      {
                        'title': 'Today vs Yesterday',
                        'value': '${todayVsYesterday >= 0 ? '+' : ''}${todayVsYesterday.toStringAsFixed(1)}%',
                        'desc': 'Today: ₱${(data['today'] as double).toStringAsFixed(2)}  •  '
                            'Yesterday: ₱${(data['yesterday'] as double).toStringAsFixed(2)}',
                        'positive': todayVsYesterday >= 0,
                      },
                      {
                        'title': 'This Week vs Last Week',
                        'value': '${weekVsWeek >= 0 ? '+' : ''}${weekVsWeek.toStringAsFixed(1)}%',
                        'desc': 'This week: ₱${(data['thisWeek'] as double).toStringAsFixed(2)}  •  '
                            'Last week: ₱${(data['lastWeek'] as double).toStringAsFixed(2)}',
                        'positive': weekVsWeek >= 0,
                      },
                      {
                        'title': 'Average Transaction',
                        'value': '₱${avgTx.toStringAsFixed(2)}',
                        'desc': txCount > 0 ? 'Based on $txCount transactions' : 'No transactions yet',
                        'positive': true,
                      },
                    ];

                    return rows.map((ins) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: AppTheme.cardColor(context),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: AppTheme.cardShadow(context)),
                        child: Row(children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(ins['title'] as String,
                                style: const TextStyle(
                                    color: AppTheme.mutedForeground, fontSize: 13)),
                            Text(ins['desc'] as String,
                                style: const TextStyle(fontSize: 12, color: AppTheme.mutedForeground)),
                          ])),
                          Text(ins['value'] as String,
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
                                  color: (ins['positive'] as bool) ? Colors.green : Colors.red)),
                          const SizedBox(width: 6),
                          Icon(
                            (ins['positive'] as bool) ? Icons.trending_up : Icons.trending_down,
                            color: (ins['positive'] as bool) ? Colors.green : Colors.red),
                        ]),
                      ),
                    ));
                  })(),
                  const SizedBox(height: 6),

                  // Top selling products
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: AppTheme.cardColor(context),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: AppTheme.cardShadow(context)),
                    child: Column(children: [
                      const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text('Best-Selling Products',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      ]),
                      if (_topProducts.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text('No sales recorded yet.',
                              style: TextStyle(color: AppTheme.mutedForeground)),
                        )
                      else
                        ..._topProducts.asMap().entries.map((e) {
                          final p = e.value;
                          return Column(children: [
                            const Divider(height: 16),
                            Row(children: [
                              Container(
                                width: 32, height: 32,
                                decoration: BoxDecoration(
                                    color: AppTheme.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8)),
                                child: Center(child: Text('#${e.key + 1}',
                                    style: const TextStyle(color: AppTheme.primary,
                                        fontSize: 12, fontWeight: FontWeight.bold)))),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(p.productName,
                                    style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                                Text('${p.unitsSold} sold',
                                    style: const TextStyle(
                                        color: AppTheme.mutedForeground, fontSize: 12)),
                              ])),
                              Text('₱${p.revenue.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                      color: AppTheme.primary, fontWeight: FontWeight.w600)),
                            ]),
                          ]);
                        }),
                    ]),
                  ),
                  const SizedBox(height: 16),

                  // Slow-moving products
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: AppTheme.cardColor(context),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: AppTheme.cardShadow(context)),
                    child: Column(children: [
                      const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text('Slow-Moving Products',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      ]),
                      const SizedBox(height: 2),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Consider a promo or smaller restock for these',
                            style: TextStyle(color: AppTheme.mutedForeground, fontSize: 12)),
                      ),
                      if (_slowProducts.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text('No sales recorded yet.',
                              style: TextStyle(color: AppTheme.mutedForeground)),
                        )
                      else
                        ..._slowProducts.map((p) => Column(children: [
                              const Divider(height: 16),
                              Row(children: [
                                Text(p.emoji, style: const TextStyle(fontSize: 22)),
                                const SizedBox(width: 12),
                                Expanded(child: Text(p.productName,
                                    style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14))),
                                Text('${p.unitsSold} sold',
                                    style: const TextStyle(
                                        color: Colors.orange, fontSize: 12, fontWeight: FontWeight.w600)),
                              ]),
                            ])),
                    ]),
                  ),
                  const SizedBox(height: 16),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}
