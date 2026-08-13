// ─── ENUMS ─────────────────────────────────────────────────────────────────

enum UtangStatus { paid, pending, overdue }

UtangStatus utangStatusFromString(String s) {
  switch (s) {
    case 'paid':    return UtangStatus.paid;
    case 'overdue': return UtangStatus.overdue;
    default:        return UtangStatus.pending;
  }
}

String utangStatusToString(UtangStatus s) {
  switch (s) {
    case UtangStatus.paid:    return 'paid';
    case UtangStatus.overdue: return 'overdue';
    case UtangStatus.pending: return 'pending';
  }
}

// ─── PRODUCT ───────────────────────────────────────────────────────────────

class Product {
  final int id;
  final String name;
  final double price;
  final String emoji;
  final String category;
  int stock;
  final int lowStockThreshold;
  final bool isFavorite;
  // Cost price for margin tracking (feature: restock/margin)
  final double costPrice;
  // Tingi (sub-unit / per-piece) selling support
  final bool isTingi;
  final int piecesPerPack;
  final double piecePrice;
  // Loose pieces already broken out of an opened pack, ready to sell individually
  final int openPackPieces;
  // Local file path to a photo of the product, if the owner added one.
  // Null/empty means fall back to the emoji icon.
  final String? imagePath;

  Product({
    this.id = 0,
    required this.name,
    required this.price,
    required this.emoji,
    required this.category,
    required this.stock,
    this.lowStockThreshold = 20,
    this.isFavorite = false,
    this.costPrice = 0,
    this.isTingi = false,
    this.piecesPerPack = 1,
    this.piecePrice = 0,
    this.openPackPieces = 0,
    this.imagePath,
  });

  /// Selling price minus cost price. Null if no cost has been recorded yet.
  double? get margin => costPrice > 0 ? price - costPrice : null;
  double? get marginPercent => costPrice > 0 ? ((price - costPrice) / costPrice) * 100 : null;

  factory Product.fromMap(Map<String, dynamic> m) => Product(
        id: m['id'] as int,
        name: m['name'] as String,
        price: (m['price'] as num).toDouble(),
        emoji: m['emoji'] as String,
        category: m['category'] as String,
        stock: m['stock'] as int,
        lowStockThreshold: m['low_stock_threshold'] as int? ?? 20,
        isFavorite: (m['is_favorite'] as int? ?? 0) == 1,
        costPrice: (m['cost_price'] as num?)?.toDouble() ?? 0,
        isTingi: (m['is_tingi'] as int? ?? 0) == 1,
        piecesPerPack: m['pieces_per_pack'] as int? ?? 1,
        piecePrice: (m['piece_price'] as num?)?.toDouble() ?? 0,
        openPackPieces: m['open_pack_pieces'] as int? ?? 0,
        imagePath: m['image_path'] as String?,
      );

  Map<String, dynamic> toMap() => {
        if (id != 0) 'id': id,
        'name': name,
        'price': price,
        'emoji': emoji,
        'category': category,
        'stock': stock,
        'low_stock_threshold': lowStockThreshold,
        'is_favorite': isFavorite ? 1 : 0,
        'cost_price': costPrice,
        'is_tingi': isTingi ? 1 : 0,
        'pieces_per_pack': piecesPerPack,
        'piece_price': piecePrice,
        'open_pack_pieces': openPackPieces,
        'image_path': imagePath,
      };

  Product copyWith({
    int? id, String? name, double? price, String? emoji,
    String? category, int? stock, int? lowStockThreshold, bool? isFavorite,
    double? costPrice, bool? isTingi, int? piecesPerPack, double? piecePrice,
    int? openPackPieces, String? imagePath,
  }) => Product(
        id: id ?? this.id,
        name: name ?? this.name,
        price: price ?? this.price,
        emoji: emoji ?? this.emoji,
        category: category ?? this.category,
        stock: stock ?? this.stock,
        lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
        isFavorite: isFavorite ?? this.isFavorite,
        costPrice: costPrice ?? this.costPrice,
        isTingi: isTingi ?? this.isTingi,
        piecesPerPack: piecesPerPack ?? this.piecesPerPack,
        piecePrice: piecePrice ?? this.piecePrice,
        openPackPieces: openPackPieces ?? this.openPackPieces,
        imagePath: imagePath ?? this.imagePath,
      );
}

// ─── CART ITEM ─────────────────────────────────────────────────────────────

class CartItem {
  final Product product;
  int quantity;
  // When true, `quantity` counts individual pieces sold at product.piecePrice
  // instead of whole packs sold at product.price.
  final bool isPiece;

  CartItem({required this.product, this.quantity = 1, this.isPiece = false});

  double get unitPrice => isPiece ? product.piecePrice : product.price;
  double get subtotal => unitPrice * quantity;
  String get unitLabel => isPiece ? 'piece' : 'pack';
}

// ─── CUSTOMER ──────────────────────────────────────────────────────────────

class Customer {
  final int id;
  final String name;
  final String? phone;
  double totalUtang;
  final String status;
  final String dueDate;
  final String lastPurchase;
  final String joinDate;
  // Owner-set credit ceiling for this customer. 0 = no limit.
  final double utangLimit;

  Customer({
    this.id = 0,
    required this.name,
    this.phone,
    required this.totalUtang,
    required this.status,
    required this.dueDate,
    required this.lastPurchase,
    required this.joinDate,
    this.utangLimit = 0,
  });

  UtangStatus get utangStatus => utangStatusFromString(status);

  factory Customer.fromMap(Map<String, dynamic> m) => Customer(
        id: m['id'] as int,
        name: m['name'] as String,
        phone: m['phone'] as String?,
        totalUtang: (m['total_utang'] as num).toDouble(),
        status: m['status'] as String,
        dueDate: m['due_date'] as String,
        lastPurchase: m['last_purchase'] as String,
        joinDate: m['join_date'] as String? ?? 'N/A',
        utangLimit: (m['utang_limit'] as num?)?.toDouble() ?? 0,
      );

  Map<String, dynamic> toMap() => {
        if (id != 0) 'id': id,
        'name': name,
        'phone': phone,
        'total_utang': totalUtang,
        'status': status,
        'due_date': dueDate,
        'last_purchase': lastPurchase,
        'join_date': joinDate,
        'utang_limit': utangLimit,
      };
}

// ─── UTANG RECORD ──────────────────────────────────────────────────────────

class UtangRecord {
  final int id;
  final int customerId;
  final double amount;
  final String? itemsDescription;
  final String dueDate;
  final bool isPaid;
  final String createdAt;

  UtangRecord({
    this.id = 0,
    required this.customerId,
    required this.amount,
    this.itemsDescription,
    required this.dueDate,
    this.isPaid = false,
    required this.createdAt,
  });

  factory UtangRecord.fromMap(Map<String, dynamic> m) => UtangRecord(
        id: m['id'] as int,
        customerId: m['customer_id'] as int,
        amount: (m['amount'] as num).toDouble(),
        itemsDescription: m['items_description'] as String?,
        dueDate: m['due_date'] as String,
        isPaid: (m['is_paid'] as int? ?? 0) == 1,
        createdAt: m['created_at'] as String,
      );

  Map<String, dynamic> toMap() => {
        if (id != 0) 'id': id,
        'customer_id': customerId,
        'amount': amount,
        'items_description': itemsDescription,
        'due_date': dueDate,
        'is_paid': isPaid ? 1 : 0,
        'created_at': createdAt,
      };
}

// ─── TRANSACTION ───────────────────────────────────────────────────────────

class TransactionItem {
  final int id;
  final int transactionId;
  final int productId;
  final String productName;
  final double price;
  final int quantity;

  TransactionItem({
    this.id = 0,
    required this.transactionId,
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
  });

  double get subtotal => price * quantity;

  factory TransactionItem.fromMap(Map<String, dynamic> m) => TransactionItem(
        id: m['id'] as int,
        transactionId: m['transaction_id'] as int,
        productId: m['product_id'] as int,
        productName: m['product_name'] as String,
        price: (m['price'] as num).toDouble(),
        quantity: m['quantity'] as int,
      );
}

class SaleTransaction {
  final int id;
  final String receiptNo;
  final String date;
  final String time;
  final double total;
  final String paymentMethod;
  final double cashReceived;
  final double changeAmount;
  final String createdAt;
  final List<TransactionItem> items;

  SaleTransaction({
    this.id = 0,
    required this.receiptNo,
    required this.date,
    required this.time,
    required this.total,
    this.paymentMethod = 'Cash',
    required this.cashReceived,
    required this.changeAmount,
    required this.createdAt,
    this.items = const [],
  });

  int get itemCount => items.fold(0, (s, i) => s + i.quantity);

  factory SaleTransaction.fromMap(
      Map<String, dynamic> m, List<TransactionItem> items) =>
      SaleTransaction(
        id: m['id'] as int,
        receiptNo: m['receipt_no'] as String,
        date: m['date'] as String,
        time: m['time'] as String,
        total: (m['total'] as num).toDouble(),
        paymentMethod: m['payment_method'] as String,
        cashReceived: (m['cash_received'] as num).toDouble(),
        changeAmount: (m['change_amount'] as num).toDouble(),
        createdAt: m['created_at'] as String,
        items: items,
      );

  Map<String, dynamic> toMap() => {
        if (id != 0) 'id': id,
        'receipt_no': receiptNo,
        'date': date,
        'time': time,
        'total': total,
        'payment_method': paymentMethod,
        'cash_received': cashReceived,
        'change_amount': changeAmount,
        'created_at': createdAt,
      };
}

// ─── UTANG PAYMENT LEDGER ──────────────────────────────────────────────────
// Individual partial payments a customer makes against their utang balance,
// so both sides can see a running history instead of just one final number.

class UtangPayment {
  final int id;
  final int customerId;
  final double amount;
  final String date;
  final String? note;
  final String createdAt;

  UtangPayment({
    this.id = 0,
    required this.customerId,
    required this.amount,
    required this.date,
    this.note,
    required this.createdAt,
  });

  factory UtangPayment.fromMap(Map<String, dynamic> m) => UtangPayment(
        id: m['id'] as int,
        customerId: m['customer_id'] as int,
        amount: (m['amount'] as num).toDouble(),
        date: m['date'] as String,
        note: m['note'] as String?,
        createdAt: m['created_at'] as String,
      );

  Map<String, dynamic> toMap() => {
        if (id != 0) 'id': id,
        'customer_id': customerId,
        'amount': amount,
        'date': date,
        'note': note,
        'created_at': createdAt,
      };
}

// ─── RESTOCK RECORD ────────────────────────────────────────────────────────
// A single delivery/purchase from a supplier. Lets the owner see real cost
// vs. selling price instead of only tracking stock counts.

class RestockRecord {
  final int id;
  final int productId;
  final String productName;
  final String? supplierName;
  final int quantity;
  final double costPerUnit;
  final String date;
  final String createdAt;

  RestockRecord({
    this.id = 0,
    required this.productId,
    required this.productName,
    this.supplierName,
    required this.quantity,
    required this.costPerUnit,
    required this.date,
    required this.createdAt,
  });

  double get totalCost => quantity * costPerUnit;

  factory RestockRecord.fromMap(Map<String, dynamic> m) => RestockRecord(
        id: m['id'] as int,
        productId: m['product_id'] as int,
        productName: m['product_name'] as String,
        supplierName: m['supplier_name'] as String?,
        quantity: m['quantity'] as int,
        costPerUnit: (m['cost_per_unit'] as num).toDouble(),
        date: m['date'] as String,
        createdAt: m['created_at'] as String,
      );

  Map<String, dynamic> toMap() => {
        if (id != 0) 'id': id,
        'product_id': productId,
        'product_name': productName,
        'supplier_name': supplierName,
        'quantity': quantity,
        'cost_per_unit': costPerUnit,
        'date': date,
        'created_at': createdAt,
      };
}

// ─── E-LOAD / GCASH SALE ───────────────────────────────────────────────────
// Load, GCash cash-in/cash-out, and other digital-wallet resale transactions
// — a real revenue line for sari-sari stores that a generic POS ignores.

enum EloadType { load, gcashCashIn, gcashCashOut, other }

EloadType eloadTypeFromString(String s) {
  switch (s) {
    case 'gcash_cash_in':  return EloadType.gcashCashIn;
    case 'gcash_cash_out': return EloadType.gcashCashOut;
    case 'other':          return EloadType.other;
    default:                return EloadType.load;
  }
}

String eloadTypeToString(EloadType t) {
  switch (t) {
    case EloadType.gcashCashIn:  return 'gcash_cash_in';
    case EloadType.gcashCashOut: return 'gcash_cash_out';
    case EloadType.other:        return 'other';
    case EloadType.load:         return 'load';
  }
}

String eloadTypeLabel(EloadType t) {
  switch (t) {
    case EloadType.gcashCashIn:  return 'GCash Cash-In';
    case EloadType.gcashCashOut: return 'GCash Cash-Out';
    case EloadType.other:        return 'Other';
    case EloadType.load:         return 'E-Load';
  }
}

class EloadSale {
  final int id;
  final String type;
  final String? customerName;
  final double amount;
  final double commission;
  final String date;
  final String createdAt;

  EloadSale({
    this.id = 0,
    required this.type,
    this.customerName,
    required this.amount,
    this.commission = 0,
    required this.date,
    required this.createdAt,
  });

  EloadType get eloadType => eloadTypeFromString(type);

  factory EloadSale.fromMap(Map<String, dynamic> m) => EloadSale(
        id: m['id'] as int,
        type: m['type'] as String,
        customerName: m['customer_name'] as String?,
        amount: (m['amount'] as num).toDouble(),
        commission: (m['commission'] as num?)?.toDouble() ?? 0,
        date: m['date'] as String,
        createdAt: m['created_at'] as String,
      );

  Map<String, dynamic> toMap() => {
        if (id != 0) 'id': id,
        'type': type,
        'customer_name': customerName,
        'amount': amount,
        'commission': commission,
        'date': date,
        'created_at': createdAt,
      };
}

// ─── DAILY CASH COUNT ──────────────────────────────────────────────────────
// End-of-day cash drawer reconciliation: expected (from recorded sales) vs.
// actual counted cash, so shortages get caught the same day.

class CashCount {
  final int id;
  final String date;
  final double expectedCash;
  final double actualCash;
  final String? notes;
  final String createdAt;

  CashCount({
    this.id = 0,
    required this.date,
    required this.expectedCash,
    required this.actualCash,
    this.notes,
    required this.createdAt,
  });

  double get difference => actualCash - expectedCash;
  bool get isShort => difference < 0;

  factory CashCount.fromMap(Map<String, dynamic> m) => CashCount(
        id: m['id'] as int,
        date: m['date'] as String,
        expectedCash: (m['expected_cash'] as num).toDouble(),
        actualCash: (m['actual_cash'] as num).toDouble(),
        notes: m['notes'] as String?,
        createdAt: m['created_at'] as String,
      );

  Map<String, dynamic> toMap() => {
        if (id != 0) 'id': id,
        'date': date,
        'expected_cash': expectedCash,
        'actual_cash': actualCash,
        'notes': notes,
        'created_at': createdAt,
      };
}

// ─── PRODUCT SALES SUMMARY (for best/slow-mover reports) ──────────────────

class ProductSalesSummary {
  final String productName;
  final String emoji;
  final int unitsSold;
  final double revenue;

  ProductSalesSummary({
    required this.productName,
    required this.emoji,
    required this.unitsSold,
    required this.revenue,
  });
}
