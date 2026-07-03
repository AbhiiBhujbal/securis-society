class ExpenseModel {
  final int id;
  final int? societyId;
  final String? category;
  final String title;
  final String? description;
  final double amount;
  final String? paymentMode;
  final String? vendorName;
  final String? receiptImage;
  final String? expenseDate;
  final String? recordedBy;
  final String? createdAt;

  ExpenseModel({
    required this.id,
    this.societyId,
    this.category,
    required this.title,
    this.description,
    required this.amount,
    this.paymentMode,
    this.vendorName,
    this.receiptImage,
    this.expenseDate,
    this.recordedBy,
    this.createdAt,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      category: json['category'],
      title: json['title'] ?? '',
      description: json['description'],
      amount: (json['amount'] ?? 0).toDouble(),
      paymentMode: json['payment_mode'],
      vendorName: json['vendor_name'],
      receiptImage: json['receipt_image'],
      expenseDate: json['expense_date'],
      recordedBy: json['recorded_by'],
      createdAt: json['created_at'],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'society_id': societyId,
        'category': category,
        'title': title,
        'description': description,
        'amount': amount,
        'payment_mode': paymentMode,
        'vendor_name': vendorName,
        'receipt_image': receiptImage,
        'expense_date': expenseDate,
        'recorded_by': recordedBy,
      };
}

class ExpenseCategoryModel {
  final int id;
  final String name;

  ExpenseCategoryModel({required this.id, required this.name});

  factory ExpenseCategoryModel.fromJson(Map<String, dynamic> json) {
    return ExpenseCategoryModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
    );
  }
}

class LedgerEntryModel {
  final int id;
  final String? type;
  final String? category;
  final String? description;
  final double amount;
  final String? date;
  final String? createdAt;

  LedgerEntryModel({
    required this.id,
    this.type,
    this.category,
    this.description,
    required this.amount,
    this.date,
    this.createdAt,
  });

  factory LedgerEntryModel.fromJson(Map<String, dynamic> json) {
    return LedgerEntryModel(
      id: json['id'] ?? 0,
      type: json['type'],
      category: json['category'],
      description: json['description'],
      amount: (json['amount'] ?? 0).toDouble(),
      date: json['date'],
      createdAt: json['created_at'],
    );
  }
}
