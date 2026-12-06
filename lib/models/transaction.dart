class BusinessTransaction {
  final String id;
  final String title;
  final String category;
  final double amount;
  final bool isIncome;
  final String mode;
  final DateTime createdAt;
  final String? customerName;
  final String? description;

  BusinessTransaction({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.isIncome,
    required this.mode,
    required this.createdAt,
    this.customerName,
    this.description,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'amount': amount,
        'isIncome': isIncome,
        'mode': mode,
        'createdAt': createdAt.toIso8601String(),
        'customerName': customerName,
        'description': description,
      };

  factory BusinessTransaction.fromJson(Map<String, dynamic> j) =>
      BusinessTransaction(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? 'Transaction').toString(),
        category: (j['category'] ?? 'General').toString(),
        amount: (j['amount'] as num).toDouble(),
        isIncome: j['isIncome'] == true,
        mode: (j['mode'] ?? 'Cash').toString(),
        createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()) ??
            DateTime.now(),
        customerName: (j['customerName'] as String?)?.trim().isNotEmpty == true
            ? (j['customerName'] as String).trim()
            : null,
        description: (j['description'] as String?)?.trim().isNotEmpty == true
            ? (j['description'] as String).trim()
            : null,
      );
}
