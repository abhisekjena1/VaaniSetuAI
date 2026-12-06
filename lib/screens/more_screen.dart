import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/transaction.dart';
import '../services/ledger_service.dart';

const String _backendBaseUrl = 'http://192.168.29.221:8000';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('More tools')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _item(
                Icons.document_scanner,
                'Scan a bill',
                'Capture a receipt and extract visible details',
                () => showBillScanFlow(context)),
            _item(
                Icons.receipt_long,
                'GST & records',
                'Review sales and expenses for your records',
                () => showGstWorkspace(context)),
            _item(
                Icons.link,
                'UPI payment request',
                'Open a UPI app with a prefilled payment request',
                () => showUpiPaymentFlow(context)),
            _item(
                Icons.file_download,
                'Export ledger CSV',
                'Copy transaction records as CSV',
                () => exportLedgerCsv(context)),
            _item(
                Icons.insights,
                'Business summary',
                'View a summary calculated from your saved ledger',
                () => showBusinessSummary(context)),
            _item(Icons.security, 'Privacy & security',
                'How prototype data is stored', () => showPrivacyInfo(context)),
            _item(
                Icons.cloud_done,
                'Backend connection',
                'Check VaaniSetu backend availability',
                () => checkBackend(context)),
            const SizedBox(height: 20),
            const Text('VaaniSetu AI • FixLab • Prototype v1.0.0',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.blueGrey, fontSize: 12)),
          ],
        ),
      );

  Widget _item(
          IconData icon, String title, String subtitle, VoidCallback tap) =>
      Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFE2F8EA),
            child: Icon(icon, color: const Color(0xFF008C50)),
          ),
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: tap,
        ),
      );
}

Future<void> showBillScanFlow(BuildContext context) async {
  final picker = ImagePicker();
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Wrap(children: [
        ListTile(
          leading: const Icon(Icons.camera_alt),
          title: const Text('Take a photo'),
          onTap: () => Navigator.pop(ctx, ImageSource.camera),
        ),
        ListTile(
          leading: const Icon(Icons.photo_library),
          title: const Text('Choose from gallery'),
          onTap: () => Navigator.pop(ctx, ImageSource.gallery),
        ),
      ]),
    ),
  );
  if (source == null || !context.mounted) return;

  XFile? image;
  try {
    image = await picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1800,
      maxHeight: 1800,
    );
  } catch (e) {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Camera could not open'),
        content: Text(
            'Please allow Camera permission for VaaniSetu in Android Settings, or choose a bill image from Gallery.\n\nDetails: $e'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
    return;
  }
  if (image == null || !context.mounted) return;

  final bytes = await image.readAsBytes();
  final mime =
      image.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const AlertDialog(
      content: Row(children: [
        SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2)),
        SizedBox(width: 14),
        Expanded(child: Text('Bill captured. Trying Gemini extraction…')),
      ]),
    ),
  );

  String result;
  String status;
  try {
    final response = await http
        .post(
          Uri.parse('$_backendBaseUrl/bill-scan'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(
              {'image_base64': base64Encode(bytes), 'mime_type': mime}),
        )
        .timeout(const Duration(seconds: 35));

    final decoded = jsonDecode(response.body);
    if (response.statusCode == 200 &&
        decoded is Map &&
        decoded['success'] == true) {
      result =
          decoded['extraction']?.toString() ?? 'No readable details found.';
      status = 'Gemini extraction completed';
    } else {
      result =
          'The bill photo was captured successfully, but Gemini extraction is unavailable.\n\nYou can still use this photo as a demonstration capture. Check that the backend is running and the phone and Mac are on the same Wi-Fi.\n\nServer response: ${response.statusCode}';
      status = 'Photo captured • extraction unavailable';
    }
  } catch (e) {
    result =
        'The bill photo was captured successfully, but the backend could not be reached.\n\nCheck that the backend is running on port 8000 and that _backendBaseUrl in more_screen.dart matches your Mac Wi-Fi IP.\n\nDetails: $e';
    status = 'Photo captured • offline preview';
  }

  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true).pop();
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Bill scan result'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(bytes,
                  height: 150, width: double.infinity, fit: BoxFit.contain),
            ),
            const SizedBox(height: 12),
            Text(status, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SelectableText(result),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
      ],
    ),
  );
}

Future<void> showGstWorkspace(BuildContext context) async {
  List<BusinessTransaction> items = [];
  String? loadError;
  try {
    items = await LedgerService().load();
  } catch (e) {
    loadError = e.toString();
  }
  if (!context.mounted) return;

  final sales =
      items.where((e) => e.isIncome).fold<double>(0, (a, b) => a + b.amount);
  final expenses =
      items.where((e) => !e.isIncome).fold<double>(0, (a, b) => a + b.amount);
  final net = sales - expenses;
  final rows = items.map((e) {
    String cell(String v) => '"${v.replaceAll('"', '""')}"';
    return [
      cell(e.createdAt.toIso8601String()),
      cell(e.isIncome ? 'Sale' : 'Expense'),
      cell(e.title),
      e.amount.toStringAsFixed(2),
      cell(e.mode),
      cell(e.customerName ?? ''),
    ].join(',');
  }).join('\n');

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('GST & Business Records'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loadError != null)
              Text('Could not load saved records: $loadError'),
            _recordSummaryTile('Recorded sales', sales, Colors.green),
            _recordSummaryTile('Recorded expenses', expenses, Colors.red),
            _recordSummaryTile('Net business activity', net, null),
            const SizedBox(height: 8),
            Text('Transactions recorded: ${items.length}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const Divider(height: 22),
            const Text('GST records demonstration',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            const Text(
                'This workspace organises your recorded sales and expenses for review. GST rates, tax liability, input tax credit and return filing are not calculated or verified in this prototype.'),
            const SizedBox(height: 8),
            const Text('Recent entries',
                style: TextStyle(fontWeight: FontWeight.bold)),
            if (items.isEmpty)
              const Text(
                  'No transactions recorded yet. Add a sale or expense in Ledger to see it here.'),
            ...items.take(5).map((e) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(e.title,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                      '${e.createdAt.day}/${e.createdAt.month}/${e.createdAt.year} • ${e.mode}'),
                  trailing: Text('₹${e.amount.toStringAsFixed(2)}'),
                )),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            final csv =
                'Date,Type,Description,Amount,Payment mode,Party\n$rows';
            await Clipboard.setData(ClipboardData(text: csv));
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted)
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('GST records CSV copied to clipboard.')),
              );
          },
          child: const Text('Copy records CSV'),
        ),
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
      ],
    ),
  );
}

Widget _recordSummaryTile(String label, double amount, Color? color) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label)),
          Text('₹${amount.toStringAsFixed(2)}',
              style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );

Future<void> showUpiPaymentFlow(BuildContext context) async {
  final upi = TextEditingController();
  final payee = TextEditingController();
  final amount = TextEditingController();
  final note = TextEditingController();
  try {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create UPI payment request'),
        content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: upi,
              decoration: const InputDecoration(labelText: 'Payee UPI ID')),
          TextField(
              controller: payee,
              decoration:
                  const InputDecoration(labelText: 'Payee / business name')),
          TextField(
              controller: amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount (₹)')),
          TextField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Payment note')),
          const SizedBox(height: 8),
          const Text(
              'This opens an installed UPI app with a prefilled payment request. It does not verify payment or create a provider-backed payment link.'),
        ])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final value = double.tryParse(amount.text.trim());
              if (!upi.text.contains('@') || value == null || value <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Enter a valid UPI ID and amount.')),
                );
                return;
              }
              final uri = Uri(
                scheme: 'upi',
                host: 'pay',
                queryParameters: {
                  'pa': upi.text.trim(),
                  'pn': payee.text.trim(),
                  'am': value.toStringAsFixed(2),
                  'cu': 'INR',
                  'tn': note.text.trim(),
                },
              );
              final launched =
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
              if (ctx.mounted) Navigator.pop(ctx);
              if (!launched && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('No compatible UPI app was found.')),
                );
              }
            },
            child: const Text('Open UPI app'),
          ),
        ],
      ),
    );
  } finally {
    upi.dispose();
    payee.dispose();
    amount.dispose();
    note.dispose();
  }
}

Future<void> exportLedgerCsv(BuildContext context) async {
  try {
    final items = await LedgerService().load();
    final lines = <String>[
      'Date,Type,Description,Amount,Payment mode,Customer/Supplier'
    ];
    for (final item in items) {
      String cell(String value) => '"${value.replaceAll('"', '""')}"';
      lines.add([
        cell(item.createdAt.toIso8601String()),
        cell(item.isIncome ? 'Sale' : 'Expense'),
        cell(item.title),
        item.amount.toStringAsFixed(2),
        cell(item.mode),
        cell(item.customerName ?? ''),
      ].join(','));
    }
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Ledger CSV copied. Paste it into a spreadsheet.')),
      );
  } catch (error) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $error')),
      );
  }
}

Future<void> showBusinessSummary(BuildContext context) async {
  final items = await LedgerService().load();
  final sales =
      items.where((e) => e.isIncome).fold<double>(0, (a, b) => a + b.amount);
  final expenses =
      items.where((e) => !e.isIncome).fold<double>(0, (a, b) => a + b.amount);
  final modes = <String, double>{};
  for (final item in items) {
    modes[item.mode] = (modes[item.mode] ?? 0) + item.amount;
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Business summary'),
      content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sales: ₹${sales.toStringAsFixed(2)}'),
            Text('Expenses: ₹${expenses.toStringAsFixed(2)}'),
            Text('Net: ₹${(sales - expenses).toStringAsFixed(2)}'),
            Text('Transactions: ${items.length}'),
            const Divider(),
            ...modes.entries
                .map((e) => Text('${e.key}: ₹${e.value.toStringAsFixed(2)}')),
          ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Close'))
      ],
    ),
  );
}

Future<void> showPrivacyInfo(BuildContext context) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Privacy & security'),
      content: const Text(
          'This prototype stores ledger records locally using SharedPreferences. '
          'The Gemini API key stays on the backend. Bill images are sent to your configured backend for extraction. '
          'Before production use, add authentication, encrypted storage, access controls, retention policies and audit logging.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Close'))
      ],
    ),
  );
}

Future<void> checkBackend(BuildContext context) async {
  try {
    final response = await http
        .get(Uri.parse('$_backendBaseUrl/health'))
        .timeout(const Duration(seconds: 8));
    final body = jsonDecode(response.body);
    if (!context.mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backend status'),
        content: Text('HTTP ${response.statusCode}\n${body.toString()}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close'))
        ],
      ),
    );
  } catch (error) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backend is unavailable: $error')),
      );
  }
}
