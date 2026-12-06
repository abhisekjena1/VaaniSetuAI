import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/transaction.dart';
import '../services/ledger_service.dart';
import '../widgets.dart';

class LedgerScreen extends StatefulWidget {
  const LedgerScreen({super.key});
  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  final _service = LedgerService();
  List<BusinessTransaction> _items = [];
  String _filter = 'All';
  bool _loading = true;
  String? _loadError;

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
      final items = await _service.load();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error.toString();
      });
    }
  }

  DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);

  @override
  Widget build(BuildContext context) {
    final shown = _items
        .where((item) =>
            _filter == 'All' ||
            (_filter == 'Sales' && item.isIncome) ||
            (_filter == 'Expenses' && !item.isIncome))
        .toList();
    final sales =
        _items.where((e) => e.isIncome).fold<double>(0, (a, b) => a + b.amount);
    final expenses = _items
        .where((e) => !e.isIncome)
        .fold<double>(0, (a, b) => a + b.amount);
    final grouped = <DateTime, List<BusinessTransaction>>{};
    for (final item in shown) {
      grouped.putIfAbsent(_day(item.createdAt), () => []).add(item);
    }
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(title: const Text('Business ledger'), actions: [
        IconButton(
            tooltip: 'Refresh ledger',
            onPressed: _load,
            icon: const Icon(Icons.refresh)),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: const Color(0xFF00A85A),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add entry'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Row(children: [
                _sum('Sales', sales, Colors.green),
                const SizedBox(width: 10),
                _sum('Expenses', expenses, Colors.red),
                const SizedBox(width: 10),
                _sum('Balance', sales - expenses, const Color(0xFF1B5E9A)),
              ]),
              const SizedBox(height: 18),
              Wrap(
                  spacing: 8,
                  children: ['All', 'Sales', 'Expenses']
                      .map((v) => ChoiceChip(
                            label: Text(v),
                            selected: _filter == v,
                            onSelected: (_) => setState(() => _filter = v),
                          ))
                      .toList()),
              const SizedBox(height: 12),
              if (_loading)
                const Center(
                    child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator()))
              else if (_loadError != null)
                Card(
                    color: Colors.red.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text('Ledger could not be loaded: $_loadError'),
                    ))
              else if (shown.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Text('No entries yet. Add your first transaction.'),
                )
              else
                ...dates.map((date) {
                  final dayItems = grouped[date]!;
                  final daySales = dayItems
                      .where((e) => e.isIncome)
                      .fold<double>(0, (a, b) => a + b.amount);
                  final dayExpenses = dayItems
                      .where((e) => !e.isIncome)
                      .fold<double>(0, (a, b) => a + b.amount);
                  final isToday = _day(DateTime.now()) == date;
                  final heading = isToday
                      ? 'Today • ${DateFormat('d MMMM yyyy').format(date)}'
                      : DateFormat('d MMMM yyyy').format(date);
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        Text(heading,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF4F0),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(children: [
                              Expanded(
                                  child: _dayTotal(
                                      'Sales', daySales, Colors.green)),
                              Expanded(
                                  child: _dayTotal(
                                      'Expenses', dayExpenses, Colors.red)),
                              Expanded(
                                  child: _dayTotal(
                                      'Net',
                                      daySales - dayExpenses,
                                      const Color(0xFF1B5E9A))),
                            ])),
                        const SizedBox(height: 8),
                        ...dayItems.map((item) => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TransactionTile(item: item),
                                if ((item.customerName ?? '').isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        left: 16, bottom: 8),
                                    child: Text(
                                        'Customer / supplier: ${item.customerName}',
                                        style: const TextStyle(
                                            color: Colors.blueGrey,
                                            fontSize: 12)),
                                  ),
                              ],
                            )),
                      ]);
                }),
              const SizedBox(height: 72),
            ]),
      ),
    );
  }

  Widget _dayTotal(String label, double value, Color color) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
        const SizedBox(height: 4),
        Text('₹${value.toStringAsFixed(0)}',
            style: TextStyle(fontWeight: FontWeight.w800, color: color)),
      ]);

  Widget _sum(String label, double value, Color color) => Expanded(
          child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(15)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(color: Colors.blueGrey, fontSize: 11)),
          const SizedBox(height: 5),
          Text('₹${value.toStringAsFixed(0)}',
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w800, fontSize: 15)),
        ]),
      ));

  Future<void> _add() async {
    final title = TextEditingController();
    final amount = TextEditingController();
    final customer = TextEditingController();
    var income = true;
    var mode = 'Cash';
    try {
      final ok = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => StatefulBuilder(
                builder: (dialogContext, setDialogState) => AlertDialog(
                  title: const Text('Add transaction'),
                  content: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    TextField(
                        controller: title,
                        decoration:
                            const InputDecoration(labelText: 'Description')),
                    TextField(
                        controller: amount,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Amount (₹)')),
                    TextField(
                        controller: customer,
                        decoration: const InputDecoration(
                            labelText: 'Customer / supplier (optional)')),
                    const SizedBox(height: 10),
                    SwitchListTile(
                        title: Text(income ? 'Sale / Income' : 'Expense'),
                        value: income,
                        onChanged: (v) => setDialogState(() => income = v)),
                    DropdownButtonFormField<String>(
                        value: mode,
                        items: ['Cash', 'UPI', 'Card', 'Bank']
                            .map((v) =>
                                DropdownMenuItem(value: v, child: Text(v)))
                            .toList(),
                        onChanged: (v) =>
                            setDialogState(() => mode = v ?? 'Cash')),
                  ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: const Text('Save'))
                  ],
                ),
              ));
      final parsed = double.tryParse(amount.text.trim().replaceAll(',', ''));
      if (ok == true &&
          title.text.trim().isNotEmpty &&
          parsed != null &&
          parsed > 0) {
        final item = BusinessTransaction(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title.text.trim(),
          category: income ? 'Sales' : 'Operations',
          amount: parsed,
          isIncome: income,
          mode: mode,
          createdAt: DateTime.now(),
          customerName:
              customer.text.trim().isEmpty ? null : customer.text.trim(),
          description: title.text.trim(),
        );
        await _service.addTransaction(item);
        await _load();
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Transaction saved to ledger.')));
      }
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not save transaction: $error')));
    } finally {
      title.dispose();
      amount.dispose();
      customer.dispose();
    }
  }
}
