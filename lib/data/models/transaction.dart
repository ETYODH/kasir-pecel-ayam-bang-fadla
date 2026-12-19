class TransactionRecord {
  final int? id;
  final String transactionNumber;
  final int total;
  final String paymentMethod;
  final int? amountPaid;
  final int? changeAmount;
  final DateTime createdAt;

  const TransactionRecord({
    this.id,
    required this.transactionNumber,
    required this.total,
    required this.paymentMethod,
    this.amountPaid,
    this.changeAmount,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'transaction_number': transactionNumber,
        'total': total,
        'payment_method': paymentMethod,
        'amount_paid': amountPaid,
        'change_amount': changeAmount,
        'created_at': createdAt.toIso8601String(),
      };

  factory TransactionRecord.fromMap(Map<String, dynamic> map) => TransactionRecord(
        id: map['id'] as int?,
        transactionNumber: map['transaction_number'] as String,
        total: map['total'] as int,
        paymentMethod: map['payment_method'] as String,
        amountPaid: map['amount_paid'] as int?,
        changeAmount: map['change_amount'] as int?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );
}

class TransactionItemRecord {
  final int? id;
  final int? transactionId;
  final int? productId;
  final String productName;
  final int price;
  final int quantity;
  final int subtotal;

  const TransactionItemRecord({
    this.id,
    this.transactionId,
    this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.subtotal,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'transaction_id': transactionId,
        'product_id': productId,
        'product_name': productName,
        'price': price,
        'quantity': quantity,
        'subtotal': subtotal,
      };

  factory TransactionItemRecord.fromMap(Map<String, dynamic> map) => TransactionItemRecord(
        id: map['id'] as int?,
        transactionId: map['transaction_id'] as int?,
        productId: map['product_id'] as int?,
        productName: map['product_name'] as String,
        price: map['price'] as int,
        quantity: map['quantity'] as int,
        subtotal: map['subtotal'] as int,
      );
}

class TransactionWithItems {
  final TransactionRecord transaction;
  final List<TransactionItemRecord> items;

  const TransactionWithItems({required this.transaction, required this.items});
}
