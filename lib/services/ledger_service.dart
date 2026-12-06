import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/transaction.dart';

class LedgerService {
  static const _key = 'vaanisetu_transactions_v1';

  /// All mounted ledger consumers listen to this notifier.

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  List<BusinessTransaction> _demoTransactions() => [
        BusinessTransaction(
          id: 'seed1',
          title: 'Counter sales',
          category: 'Retail sales',
          amount: 2500,
          isIncome: true,
          mode: 'UPI',
          createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        ),
        BusinessTransaction(
          id: 'seed2',
          title: 'Stock purchase',
          category: 'Inventory',
          amount: 1800,
          isIncome: false,
          mode: 'Cash',
          createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        ),
        BusinessTransaction(
          id: 'seed3',
          title: 'Transport',
          category: 'Operations',
          amount: 600,
          isIncome: false,
          mode: 'Cash',
          createdAt: DateTime.now().subtract(const Duration(hours: 5)),
        ),
      ];

  Future<List<BusinessTransaction>> load() async {
    final prefs = await SharedPreferences.getInstance();

    final raw = prefs.getString(_key);

    if (raw == null) {
      final seeds = _demoTransactions();

      await prefs.setString(
        _key,
        jsonEncode(seeds.map((item) => item.toJson()).toList()),
      );

      return _sort(seeds);
    }

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) {
        throw const FormatException('Ledger data is not a list.');
      }

      final items = decoded
          .map((item) => BusinessTransaction.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList();

      return _sort(items);
    } catch (error) {
      // Do not silently overwrite corrupted user data with demo data.

      throw FormatException('Could not read saved ledger data: $error');
    }
  }

  Future<void> save(List<BusinessTransaction> items) async {
    final prefs = await SharedPreferences.getInstance();

    final sorted = _sort(items);

    final success = await prefs.setString(
      _key,
      jsonEncode(sorted.map((item) => item.toJson()).toList()),
    );

    if (!success) {
      throw StateError('Android did not confirm that the ledger was saved.');
    }

    revision.value++;
  }

  Future<void> addTransaction(BusinessTransaction item) async {
    final existing = await load();

    if (existing.any((entry) => entry.id == item.id)) {
      throw StateError('This transaction has already been added.');
    }

    await save([item, ...existing]);
  }

  /// Returns transactions for a calendar day using the device's local date.
  Future<List<BusinessTransaction>> loadForDay(DateTime day) async {
    final items = await load();
    return items
        .where((item) =>
            item.createdAt.year == day.year &&
            item.createdAt.month == day.month &&
            item.createdAt.day == day.day)
        .toList();
  }

  List<BusinessTransaction> _sort(List<BusinessTransaction> items) {
    return [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
}
