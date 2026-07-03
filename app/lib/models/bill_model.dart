class BillItemModel {
  final int? id;
  final String headName;
  final double amount;
  final String? description;

  BillItemModel({
    this.id,
    required this.headName,
    required this.amount,
    this.description,
  });

  factory BillItemModel.fromJson(Map<String, dynamic> json) {
    return BillItemModel(
      id: json['id'],
      headName: json['head_name'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      description: json['description'],
    );
  }
}

class BillModel {
  final int id;
  final int? flatId;
  final int month;
  final int year;
  final double totalAmount;
  final String? dueDate;
  final double penaltyAmount;
  final String status;
  final String? generatedAt;
  final String? paidAt;
  final String? flatNumber;
  final String? towerName;
  final List<BillItemModel> items;

  BillModel({
    required this.id,
    this.flatId,
    required this.month,
    required this.year,
    required this.totalAmount,
    this.dueDate,
    this.penaltyAmount = 0,
    required this.status,
    this.generatedAt,
    this.paidAt,
    this.flatNumber,
    this.towerName,
    this.items = const [],
  });

  factory BillModel.fromJson(Map<String, dynamic> json) {
    List<BillItemModel> items = [];
    if (json['items'] != null && json['items'] is List) {
      items = (json['items'] as List)
          .map((e) => BillItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return BillModel(
      id: json['id'] ?? 0,
      flatId: json['flat_id'],
      month: json['month'] ?? 1,
      year: json['year'] ?? 2024,
      totalAmount: (json['total_amount'] ?? 0).toDouble(),
      dueDate: json['due_date'],
      penaltyAmount: (json['penalty_amount'] ?? 0).toDouble(),
      status: json['status'] ?? 'pending',
      generatedAt: json['generated_at'],
      paidAt: json['paid_at'],
      flatNumber: json['flat_number'],
      towerName: json['tower_name'],
      items: items,
    );
  }

  String get monthYearLabel {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[month - 1]} $year';
  }

  bool get isOverdue {
    if (status == 'paid') return false;
    if (dueDate == null) return false;
    try {
      return DateTime.parse(dueDate!).isBefore(DateTime.now());
    } catch (_) {
      return false;
    }
  }
}

class ReceiptModel {
  final int id;
  final int? billId;
  final double amount;
  final String paymentMode;
  final String? transactionId;
  final String? paidAt;
  final String? monthYear;

  ReceiptModel({
    required this.id,
    this.billId,
    required this.amount,
    required this.paymentMode,
    this.transactionId,
    this.paidAt,
    this.monthYear,
  });

  factory ReceiptModel.fromJson(Map<String, dynamic> json) {
    return ReceiptModel(
      id: json['id'] ?? 0,
      billId: json['bill_id'],
      amount: (json['amount'] ?? 0).toDouble(),
      paymentMode: json['payment_mode'] ?? 'cash',
      transactionId: json['transaction_id'],
      paidAt: json['paid_at'],
      monthYear: json['month_year'],
    );
  }
}
