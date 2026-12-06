import 'package:flutter/material.dart';
import 'models/transaction.dart';
import 'package:intl/intl.dart';

class ActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final VoidCallback onTap;
  const ActionTile(
      {super.key,
      required this.icon,
      required this.color,
      required this.title,
      required this.subtitle,
      required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                            color: color.withOpacity(.12),
                            borderRadius: BorderRadius.circular(13)),
                        child: Icon(icon, color: color)),
                    const SizedBox(height: 12),
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF10283B))),
                    Text(subtitle,
                        style: const TextStyle(
                            fontSize: 11, color: Colors.blueGrey))
                  ]))));
}

class TransactionTile extends StatelessWidget {
  final BusinessTransaction item;
  const TransactionTile({super.key, required this.item});
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(15)),
      child: Row(children: [
        CircleAvatar(
            backgroundColor: item.isIncome
                ? const Color(0xFFE2F8EA)
                : const Color(0xFFFFE9E7),
            child: Icon(
                item.isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                color: item.isIncome ? Colors.green : Colors.red)),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(
              '${item.category} • ${item.mode} • ${DateFormat('hh:mm a').format(item.createdAt)}',
              style: const TextStyle(color: Colors.blueGrey, fontSize: 11))
        ])),
        Text('${item.isIncome ? '+' : '-'} ₹${item.amount.toStringAsFixed(0)}',
            style: TextStyle(
                fontWeight: FontWeight.w800,
                color: item.isIncome ? Colors.green : Colors.red))
      ]));
}

void showInfo(BuildContext c, String title, String message) => showDialog(
    context: c,
    builder: (_) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(c),
                  child: const Text('Got it'))
            ]));
void showPrototypeInfo(BuildContext c) => showInfo(c, 'VaaniSetu AI Prototype',
    'This is an initial Android MVP. Live Gemini audio, secure authentication, production OCR, GST filing and UPI payments require backend/provider integration.');
void showScanDemo(BuildContext c) => showInfo(c, 'Bill scan demo',
    'The bill capture screen is a prototype placeholder. Connect Gemini vision or a document OCR service to extract and validate bill fields.');
