import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/transaction.dart';
import '../services/ledger_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  List<BusinessTransaction> items = [];
  bool _loading = true;
  String? _error;
  int _rangeDays = 0; // 0 = all time

  @override
  void initState() {
    super.initState();
    LedgerService.revision.addListener(_onLedgerChanged);
    _load();
  }

  @override
  void dispose() {
    LedgerService.revision.removeListener(_onLedgerChanged);
    super.dispose();
  }

  void _onLedgerChanged() => _load();

  Future<void> _load() async {
    try {
      final result = await LedgerService().load();
      if (!mounted) return;
      setState(() {
        items = result;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cutoff = _rangeDays == 0
        ? null
        : DateTime.now().subtract(Duration(days: _rangeDays - 1));
    final filtered = items.where((item) {
      if (cutoff == null) return true;
      final day = DateTime(
          item.createdAt.year, item.createdAt.month, item.createdAt.day);
      final start = DateTime(cutoff.year, cutoff.month, cutoff.day);
      return !day.isBefore(start);
    }).toList();

    final sales = filtered
        .where((e) => e.isIncome)
        .fold<double>(0, (a, b) => a + b.amount);
    final expenses = filtered
        .where((e) => !e.isIncome)
        .fold<double>(0, (a, b) => a + b.amount);
    final net = sales - expenses;
    final total = sales + expenses;
    final modes = <String, double>{};
    for (final item in filtered) {
      modes[item.mode] = (modes[item.mode] ?? 0) + item.amount;
    }
    final daily = <DateTime, List<BusinessTransaction>>{};
    for (final item in filtered) {
      final day = DateTime(
          item.createdAt.year, item.createdAt.month, item.createdAt.day);
      daily.putIfAbsent(day, () => []).add(item);
    }
    final dailyDates = daily.keys.toList()..sort((a, b) => a.compareTo(b));
    final chartDates = dailyDates.length > 7
        ? dailyDates.sublist(dailyDates.length - 7)
        : dailyDates;
    final maxDaily = chartDates.isEmpty
        ? 1.0
        : chartDates
            .map((d) => daily[d]!.fold<double>(0, (sum, e) => sum + e.amount))
            .reduce((a, b) => a > b ? a : b);
    final denominator = total <= 0 ? 1.0 : total;

    return Scaffold(
      appBar: AppBar(title: const Text('Business insights'), actions: [
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
      ]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text('Could not load reports: $_error')))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      const Text('Business performance',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      Wrap(spacing: 8, children: [
                        _rangeChip('Today', 1),
                        _rangeChip('7 days', 7),
                        _rangeChip('30 days', 30),
                        _rangeChip('All time', 0),
                      ]),
                      const SizedBox(height: 16),
                      _metricCard('Net balance', net,
                          Icons.account_balance_wallet, Colors.blue),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(
                            child: _metricCard('Sales', sales,
                                Icons.trending_up, Colors.green)),
                        const SizedBox(width: 10),
                        Expanded(
                            child: _metricCard('Expenses', expenses,
                                Icons.trending_down, Colors.red)),
                      ]),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(
                            child: _smallMetric(
                                'Transactions', '${filtered.length}')),
                        const SizedBox(width: 10),
                        Expanded(
                            child: _smallMetric('Average entry',
                                '₹${filtered.isEmpty ? "0" : (total / filtered.length).toStringAsFixed(0)}')),
                      ]),
                      const SizedBox(height: 22),
                      const Text('Sales vs expenses',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Row(children: [
                          if (sales > 0)
                            Expanded(
                                flex: (sales / denominator * 1000)
                                    .round()
                                    .clamp(1, 1000),
                                child:
                                    Container(height: 16, color: Colors.green)),
                          if (expenses > 0)
                            Expanded(
                                flex: (expenses / denominator * 1000)
                                    .round()
                                    .clamp(1, 1000),
                                child:
                                    Container(height: 16, color: Colors.red)),
                          if (total == 0)
                            Expanded(
                                child: Container(
                                    height: 16, color: Colors.grey.shade300)),
                        ]),
                      ),
                      const SizedBox(height: 8),
                      Text('Total activity ₹${total.toStringAsFixed(0)}',
                          style: const TextStyle(color: Colors.blueGrey)),
                      const SizedBox(height: 22),
                      const Text('Payment mode breakdown',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      if (modes.isEmpty)
                        const Text('No transactions in this period.')
                      else
                        ...modes.entries.map((entry) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(children: [
                                Expanded(child: Text(entry.key)),
                                Text('₹${entry.value.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                              ]),
                            )),
                      const SizedBox(height: 22),
                      const Text('Daily activity (last 7 active days)',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      if (chartDates.isEmpty)
                        const Text('No activity to chart.')
                      else
                        ...chartDates.map((date) {
                          final dayItems = daily[date]!;
                          final daySales = dayItems
                              .where((e) => e.isIncome)
                              .fold<double>(0, (a, b) => a + b.amount);
                          final dayExpenses = dayItems
                              .where((e) => !e.isIncome)
                              .fold<double>(0, (a, b) => a + b.amount);
                          final dayTotal = daySales + dayExpenses;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(DateFormat('d MMM yyyy').format(date),
                                      style: const TextStyle(
                                          color: Colors.blueGrey,
                                          fontSize: 12)),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Row(children: [
                                      if (daySales > 0)
                                        Expanded(
                                            flex: (daySales / maxDaily * 1000)
                                                .round()
                                                .clamp(1, 1000),
                                            child: Container(
                                                height: 12,
                                                color: Colors.green)),
                                      if (dayExpenses > 0)
                                        Expanded(
                                            flex:
                                                (dayExpenses / maxDaily * 1000)
                                                    .round()
                                                    .clamp(1, 1000),
                                            child: Container(
                                                height: 12, color: Colors.red)),
                                      if (dayTotal == 0)
                                        Expanded(
                                            child: Container(
                                                height: 12,
                                                color: Colors.grey.shade300)),
                                    ]),
                                  ),
                                  Text(
                                      'Sales ₹${daySales.toStringAsFixed(0)} • Expenses ₹${dayExpenses.toStringAsFixed(0)}'),
                                ]),
                          );
                        }),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                            color: const Color(0xFFEAF4FF),
                            borderRadius: BorderRadius.circular(18)),
                        child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('GST records',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              SizedBox(height: 6),
                              Text(
                                  'These are recorded sales and expenses only. GST liability, input tax credit and return filing are not calculated.'),
                              SizedBox(height: 12),
                              Text('Credit readiness',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              SizedBox(height: 6),
                              Text(
                                  'This summary is not a credit score, loan eligibility assessment or loan approval.'),
                            ]),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _rangeChip(String label, int days) => ChoiceChip(
        label: Text(label),
        selected: _rangeDays == days,
        onSelected: (_) => setState(() => _rangeDays = days),
      );

  Widget _smallMetric(String label, String value) => Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(color: Colors.blueGrey, fontSize: 11)),
          const SizedBox(height: 5),
          Text(value,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ]),
      );

  Widget _metricCard(String title, double value, IconData icon, Color color) =>
      Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color),
          const SizedBox(height: 10),
          Text('₹ ${value.toStringAsFixed(0)}',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800, color: color)),
          Text(title,
              style: const TextStyle(color: Colors.blueGrey, fontSize: 12)),
        ]),
      );
}
