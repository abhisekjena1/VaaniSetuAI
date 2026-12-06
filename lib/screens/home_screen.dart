import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:intl/intl.dart';

import '../models/transaction.dart';
import '../services/ledger_service.dart';
import '../widgets.dart';
import 'more_screen.dart';

class HomeScreen extends StatefulWidget {
  final String merchantName;
  final String businessName;
  final VoidCallback onLive;
  final VoidCallback onLedger;

  const HomeScreen({
    super.key,
    required this.merchantName,
    required this.businessName,
    required this.onLive,
    required this.onLedger,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = LedgerService();
  final FlutterTts _tts = FlutterTts();
  List<BusinessTransaction> _items = [];
  bool _speaking = false;

  @override
  void initState() {
    super.initState();
    LedgerService.revision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    LedgerService.revision.removeListener(_load);
    _tts.stop();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final items = await _service.load();
      if (mounted) setState(() => _items = items);
    } catch (_) {
      // Keep the last successfully displayed snapshot if storage is unavailable.
    }
  }

  bool _isToday(DateTime value) {
    final now = DateTime.now();
    return value.year == now.year &&
        value.month == now.month &&
        value.day == now.day;
  }

  String _money(double value) => '₹${value.toStringAsFixed(0)}';

  Future<void> _speakBriefing({required bool hindi}) async {
    final todayItems =
        _items.where((item) => _isToday(item.createdAt)).toList();
    final sales = todayItems
        .where((item) => item.isIncome)
        .fold<double>(0, (sum, item) => sum + item.amount);
    final expenses = todayItems
        .where((item) => !item.isIncome)
        .fold<double>(0, (sum, item) => sum + item.amount);
    final net = sales - expenses;
    final cash = todayItems
        .where((item) => item.mode.toLowerCase() == 'cash')
        .fold<double>(0, (sum, item) => sum + item.amount);
    final upi = todayItems
        .where((item) => item.mode.toLowerCase() == 'upi')
        .fold<double>(0, (sum, item) => sum + item.amount);
    final other = todayItems
        .where((item) => !['cash', 'upi'].contains(item.mode.toLowerCase()))
        .fold<double>(0, (sum, item) => sum + item.amount);

    final message = hindi
        ? 'नमस्कार ${widget.merchantName} जी। आज ${todayItems.length} लेनदेन दर्ज हुए हैं। कुल बिक्री ${sales.toStringAsFixed(0)} रुपये है। कुल खर्च ${expenses.toStringAsFixed(0)} रुपये है। आज का शुद्ध बैलेंस ${net.toStringAsFixed(0)} रुपये है। कैश लेनदेन ${cash.toStringAsFixed(0)} रुपये, यूपीआई ${upi.toStringAsFixed(0)} रुपये और अन्य भुगतान ${other.toStringAsFixed(0)} रुपये हैं।'
        : 'Hello ${widget.merchantName}. Here is your business briefing for today. You have ${todayItems.length} recorded transactions. Sales are ${sales.toStringAsFixed(0)} rupees. Expenses are ${expenses.toStringAsFixed(0)} rupees. Your net balance for today is ${net.toStringAsFixed(0)} rupees. Cash transactions total ${cash.toStringAsFixed(0)} rupees, UPI transactions total ${upi.toStringAsFixed(0)} rupees, and other payment modes total ${other.toStringAsFixed(0)} rupees.';

    try {
      await _tts.stop();
      await _tts.setLanguage(hindi ? 'hi-IN' : 'en-IN');
      await _tts.setSpeechRate(0.46);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
      if (mounted) setState(() => _speaking = true);
      await _tts.speak(message);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(hindi
              ? 'इस डिवाइस पर हिन्दी आवाज़ उपलब्ध नहीं है।'
              : 'Text-to-speech is unavailable on this device.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _speaking = false);
    }
  }

  Future<void> _stopBriefing() async {
    await _tts.stop();
    if (mounted) setState(() => _speaking = false);
  }

  @override
  Widget build(BuildContext context) {
    final todayItems =
        _items.where((item) => _isToday(item.createdAt)).toList();
    final sales = todayItems
        .where((item) => item.isIncome)
        .fold<double>(0, (total, item) => total + item.amount);
    final expense = todayItems
        .where((item) => !item.isIncome)
        .fold<double>(0, (total, item) => total + item.amount);
    final todayLabel = DateFormat('d MMMM yyyy').format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/vaanisetu_logo.png', width: 30, height: 30),
            const SizedBox(width: 8),
            const Text('VaaniSetu AI',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => showPrototypeInfo(context),
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              'Namaskar, ${widget.merchantName} 👋',
              style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF10283B)),
            ),
            const SizedBox(height: 4),
            Text('${widget.businessName} • Baripada, Odisha',
                style: const TextStyle(color: Colors.blueGrey)),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF0B2B40), Color(0xFF145B54)]),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("TODAY'S SUMMARY",
                          style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                      Text(todayLabel,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(children: [
                    _metric('Sales', sales, Colors.greenAccent),
                    _metric('Expenses', expense, const Color(0xFFFFB4A9)),
                    _metric('Net', sales - expense, Colors.white),
                  ]),
                  const SizedBox(height: 10),
                  Text('${todayItems.length} transactions today',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE5ECEF)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.auto_awesome,
                          color: Color(0xFF168A78), size: 21),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text('VaaniSetu Daily Briefing',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    todayItems.isEmpty
                        ? 'Your daily briefing will be ready when you record your first transaction.'
                        : 'Hear today’s sales, expenses, net balance and payment-mode totals, calculated from your saved ledger.',
                    style: const TextStyle(
                        color: Colors.blueGrey, fontSize: 12, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  if (_speaking)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _stopBriefing,
                        icon: const Icon(Icons.stop_circle_outlined),
                        label: const Text('Stop briefing'),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _speakBriefing(hindi: false),
                            icon: const Icon(Icons.volume_up),
                            label: const Text('English'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _speakBriefing(hindi: true),
                            icon: const Icon(Icons.record_voice_over),
                            label: const Text('हिन्दी'),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 4),
                  const Text(
                    'Uses saved on-device ledger data. No figures are generated or guessed by AI.',
                    style: TextStyle(color: Colors.blueGrey, fontSize: 10),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                  child: ActionTile(
                      icon: Icons.mic,
                      color: const Color(0xFF00A85A),
                      title: 'Talk to VaaniSetu',
                      subtitle: 'Live AI agent',
                      onTap: widget.onLive)),
              const SizedBox(width: 12),
              Expanded(
                  child: ActionTile(
                      icon: Icons.document_scanner,
                      color: const Color(0xFF7655D9),
                      title: 'Scan a bill',
                      subtitle: 'OCR demo',
                      onTap: () => showBillScanFlow(context))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: ActionTile(
                      icon: Icons.receipt_long,
                      color: const Color(0xFF1687C9),
                      title: 'GST & records',
                      subtitle: 'Compliance view',
                      onTap: () => showGstWorkspace(context))),
              const SizedBox(width: 12),
              Expanded(
                  child: ActionTile(
                      icon: Icons.link,
                      color: const Color(0xFFEF8B32),
                      title: 'Payment links',
                      subtitle: 'UPI workflow demo',
                      onTap: () => showInfo(context, 'Payment links',
                          'Payment-link creation is a demo flow only. Connect an approved payment provider before processing real payments.'))),
            ]),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Recent transactions',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                TextButton(
                    onPressed: widget.onLedger, child: const Text('View all')),
              ],
            ),
            ..._items.take(3).map((item) => TransactionTile(item: item)),
            const SizedBox(height: 18),
            const Text(
                'Prototype note: demo data is stored locally on this device.',
                style: TextStyle(color: Colors.blueGrey, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _metric(String label, double amount, Color color) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('₹ ${amount.toStringAsFixed(0)}',
                style: TextStyle(
                    color: color, fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ],
        ),
      );
}
