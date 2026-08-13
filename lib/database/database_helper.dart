import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';

/// Thrown when recording utang would push a customer over their set credit limit.
class UtangLimitExceededException implements Exception {
  final double limit;
  final double attemptedTotal;
  UtangLimitExceededException(this.limit, this.attemptedTotal);
  @override
  String toString() =>
      'Utang limit of ₱${limit.toStringAsFixed(2)} would be exceeded (new total ₱${attemptedTotal.toStringAsFixed(2)})';
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('sari_sari_pos.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 3,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE products ADD COLUMN cost_price REAL NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE products ADD COLUMN is_tingi INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE products ADD COLUMN pieces_per_pack INTEGER NOT NULL DEFAULT 1');
      await db.execute('ALTER TABLE products ADD COLUMN piece_price REAL NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE products ADD COLUMN open_pack_pieces INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE customers ADD COLUMN utang_limit REAL NOT NULL DEFAULT 0');
      await _createV2Tables(db);
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE products ADD COLUMN image_path TEXT');
    }
    final count = await db.rawQuery('SELECT COUNT(*) as cnt FROM products');
    if ((count.first['cnt'] as int?) == 0) {
      await _seedData(db);
    }
  }

  Future _createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS utang_payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        note TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (customer_id) REFERENCES customers(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS restocks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        product_name TEXT NOT NULL,
        supplier_name TEXT,
        quantity INTEGER NOT NULL,
        cost_per_unit REAL NOT NULL,
        date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (product_id) REFERENCES products(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS eload_sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        customer_name TEXT,
        amount REAL NOT NULL,
        commission REAL NOT NULL DEFAULT 0,
        date TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cash_counts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        expected_cash REAL NOT NULL,
        actual_cash REAL NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');
  }

  Future _createDB(Database db, int version) async {
    // Products table
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        emoji TEXT NOT NULL,
        category TEXT NOT NULL,
        stock INTEGER NOT NULL,
        low_stock_threshold INTEGER NOT NULL DEFAULT 20,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        cost_price REAL NOT NULL DEFAULT 0,
        is_tingi INTEGER NOT NULL DEFAULT 0,
        pieces_per_pack INTEGER NOT NULL DEFAULT 1,
        piece_price REAL NOT NULL DEFAULT 0,
        open_pack_pieces INTEGER NOT NULL DEFAULT 0,
        image_path TEXT
      )
    ''');

    // Customers table
    await db.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        total_utang REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'pending',
        due_date TEXT NOT NULL,
        last_purchase TEXT NOT NULL,
        join_date TEXT NOT NULL,
        utang_limit REAL NOT NULL DEFAULT 0
      )
    ''');

    // Transactions table
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        receipt_no TEXT NOT NULL,
        date TEXT NOT NULL,
        time TEXT NOT NULL,
        total REAL NOT NULL,
        payment_method TEXT NOT NULL DEFAULT 'Cash',
        cash_received REAL NOT NULL DEFAULT 0,
        change_amount REAL NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    // Transaction items table
    await db.execute('''
      CREATE TABLE transaction_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        product_name TEXT NOT NULL,
        price REAL NOT NULL,
        quantity INTEGER NOT NULL,
        FOREIGN KEY (transaction_id) REFERENCES transactions(id)
      )
    ''');

    // Utang (credit) records table
    await db.execute('''
      CREATE TABLE utang_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        items_description TEXT,
        due_date TEXT NOT NULL,
        is_paid INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (customer_id) REFERENCES customers(id)
      )
    ''');

    await _createV2Tables(db);

    // Seed initial data
    await _seedData(db);
  }

  Future _seedData(Database db) async {
    // Seed products
    final products = [
      {'name': 'Coke 1L',       'price': 45.0,  'emoji': '🥤', 'category': 'Drinks',     'stock': 24, 'low_stock_threshold': 20, 'is_favorite': 1, 'cost_price': 35.0},
      {'name': 'Sprite 1L',     'price': 45.0,  'emoji': '🥤', 'category': 'Drinks',     'stock': 20, 'low_stock_threshold': 20, 'is_favorite': 0, 'cost_price': 35.0},
      {'name': 'Lucky Me',      'price': 12.5,  'emoji': '🍜', 'category': 'Noodles',    'stock': 50, 'low_stock_threshold': 30, 'is_favorite': 1, 'cost_price': 9.5},
      {'name': 'Pancit Canton', 'price': 13.0,  'emoji': '🍜', 'category': 'Noodles',    'stock': 45, 'low_stock_threshold': 30, 'is_favorite': 1, 'cost_price': 10.0},
      {'name': 'Chippy',        'price': 8.0,   'emoji': '🍪', 'category': 'Snacks',     'stock': 8,  'low_stock_threshold': 15, 'is_favorite': 0, 'cost_price': 6.0},
      {'name': 'Piattos',       'price': 10.0,  'emoji': '🍪', 'category': 'Snacks',     'stock': 12, 'low_stock_threshold': 15, 'is_favorite': 0, 'cost_price': 7.5},
      {'name': 'Argentina',     'price': 32.0,  'emoji': '🥫', 'category': 'Canned',     'stock': 5,  'low_stock_threshold': 10, 'is_favorite': 0, 'cost_price': 25.0},
      {'name': 'Ligo Sardines', 'price': 28.0,  'emoji': '🥫', 'category': 'Canned',     'stock': 18, 'low_stock_threshold': 10, 'is_favorite': 0, 'cost_price': 21.0},
      {'name': 'Safeguard',     'price': 35.0,  'emoji': '🧼', 'category': 'Toiletries', 'stock': 12, 'low_stock_threshold': 20, 'is_favorite': 0, 'cost_price': 27.0},
      {'name': 'Palmolive',     'price': 38.0,  'emoji': '🧼', 'category': 'Toiletries', 'stock': 10, 'low_stock_threshold': 20, 'is_favorite': 0, 'cost_price': 29.0},
      {'name': 'Sky Flakes',    'price': 7.0,   'emoji': '🍪', 'category': 'Snacks',     'stock': 40, 'low_stock_threshold': 15, 'is_favorite': 0, 'cost_price': 5.0},
      {'name': 'C2 Apple',      'price': 22.0,  'emoji': '🥤', 'category': 'Drinks',     'stock': 35, 'low_stock_threshold': 20, 'is_favorite': 1, 'cost_price': 17.0},
      // Tingi-friendly examples: sold either by the pack or by the piece
      {'name': 'Marlboro Pack',  'price': 145.0, 'emoji': '🚬', 'category': 'Tingi', 'stock': 15, 'low_stock_threshold': 5, 'is_favorite': 0, 'cost_price': 120.0, 'is_tingi': 1, 'pieces_per_pack': 20, 'piece_price': 9.0, 'open_pack_pieces': 0},
      {'name': 'Datu Puti Sachet Box', 'price': 60.0, 'emoji': '🧂', 'category': 'Tingi', 'stock': 10, 'low_stock_threshold': 5, 'is_favorite': 0, 'cost_price': 45.0, 'is_tingi': 1, 'pieces_per_pack': 12, 'piece_price': 6.0, 'open_pack_pieces': 0},
    ];
    for (final p in products) {
      await db.insert('products', p);
    }

    // Seed customers
    final customers = [
      {'name': 'Maria Santos',   'phone': '0912-111-1111', 'total_utang': 450.0,  'status': 'pending', 'due_date': 'Apr 10, 2026', 'last_purchase': 'Apr 3, 2026',  'join_date': 'Jan 10, 2026', 'utang_limit': 1000.0},
      {'name': 'Juan Dela Cruz', 'phone': '0912-222-2222', 'total_utang': 850.0,  'status': 'overdue', 'due_date': 'Apr 1, 2026',  'last_purchase': 'Mar 28, 2026', 'join_date': 'Feb 5, 2026',  'utang_limit': 1000.0},
      {'name': 'Ana Reyes',      'phone': '0912-333-3333', 'total_utang': 0.0,    'status': 'paid',    'due_date': 'Apr 5, 2026',  'last_purchase': 'Apr 5, 2026',  'join_date': 'Mar 1, 2026',  'utang_limit': 500.0},
      {'name': 'Pedro Garcia',   'phone': '0912-444-4444', 'total_utang': 320.0,  'status': 'pending', 'due_date': 'Apr 12, 2026', 'last_purchase': 'Apr 4, 2026',  'join_date': 'Jan 20, 2026', 'utang_limit': 500.0},
      {'name': 'Rosa Martinez',  'phone': '0912-555-5555', 'total_utang': 1200.0, 'status': 'overdue', 'due_date': 'Mar 30, 2026', 'last_purchase': 'Mar 25, 2026', 'join_date': 'Dec 15, 2025', 'utang_limit': 1500.0},
      {'name': 'Carlos Lopez',   'phone': '0912-666-6666', 'total_utang': 580.0,  'status': 'pending', 'due_date': 'Apr 15, 2026', 'last_purchase': 'Apr 2, 2026',  'join_date': 'Feb 28, 2026', 'utang_limit': 800.0},
    ];
    for (final c in customers) {
      await db.insert('customers', c);
    }

    // Seed transactions
    final now = DateTime.now();
    final txData = [
      {'receipt_no': 'RCP-00012345', 'date': 'Apr 5, 2026', 'time': '2:30 PM',  'total': 235.5,  'cash_received': 300.0,  'change_amount': 64.5},
      {'receipt_no': 'RCP-00012344', 'date': 'Apr 5, 2026', 'time': '1:15 PM',  'total': 112.0,  'cash_received': 150.0,  'change_amount': 38.0},
      {'receipt_no': 'RCP-00012343', 'date': 'Apr 5, 2026', 'time': '11:45 AM', 'total': 456.5,  'cash_received': 500.0,  'change_amount': 43.5},
      {'receipt_no': 'RCP-00012342', 'date': 'Apr 4, 2026', 'time': '5:20 PM',  'total': 189.0,  'cash_received': 200.0,  'change_amount': 11.0},
      {'receipt_no': 'RCP-00012341', 'date': 'Apr 4, 2026', 'time': '3:10 PM',  'total': 324.0,  'cash_received': 400.0,  'change_amount': 76.0},
      {'receipt_no': 'RCP-00012340', 'date': 'Apr 4, 2026', 'time': '12:30 PM', 'total': 78.0,   'cash_received': 100.0,  'change_amount': 22.0},
    ];
    for (final tx in txData) {
      await db.insert('transactions', {
        ...tx,
        'payment_method': 'Cash',
        'created_at': now.toIso8601String(),
      });
    }
  }

  // ─── PRODUCTS ──────────────────────────────────────────────────────────────

  Future<List<Product>> getProducts() async {
    final db = await database;
    final maps = await db.query('products', orderBy: 'name ASC');
    return maps.map((m) => Product.fromMap(m)).toList();
  }

  Future<Product?> getProductById(int id) async {
    final db = await database;
    final maps = await db.query('products', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  Future<int> insertProduct(Product product) async {
    final db = await database;
    return await db.insert('products', product.toMap());
  }

  Future<int> updateProduct(Product product) async {
    final db = await database;
    return await db.update('products', product.toMap(),
        where: 'id = ?', whereArgs: [product.id]);
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateStock(int productId, int newStock) async {
    final db = await database;
    await db.update('products', {'stock': newStock},
        where: 'id = ?', whereArgs: [productId]);
  }

  /// Average cost-per-unit across all restocks for this product, used as a
  /// fallback if the product's manually-entered cost_price is stale/zero.
  Future<double> getAverageCost(int productId) async {
    final db = await database;
    final result = await db.rawQuery(
        'SELECT AVG(cost_per_unit) as avg_cost FROM restocks WHERE product_id = ?',
        [productId]);
    return (result.first['avg_cost'] as num?)?.toDouble() ?? 0;
  }

  // ─── CUSTOMERS ─────────────────────────────────────────────────────────────

  Future<List<Customer>> getCustomers() async {
    final db = await database;
    final maps = await db.query('customers', orderBy: 'name ASC');
    return maps.map((m) => Customer.fromMap(m)).toList();
  }

  Future<Customer?> getCustomerById(int id) async {
    final db = await database;
    final maps = await db.query('customers', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Customer.fromMap(maps.first);
  }

  Future<int> insertCustomer(Customer customer) async {
    final db = await database;
    return await db.insert('customers', customer.toMap());
  }

  Future<int> updateCustomer(Customer customer) async {
    final db = await database;
    return await db.update('customers', customer.toMap(),
        where: 'id = ?', whereArgs: [customer.id]);
  }

  /// Deletes a customer along with their utang records and payment history,
  /// so nothing orphaned is left behind in related tables.
  Future<void> deleteCustomer(int id) async {
    final db = await database;
    await db.delete('utang_payments', where: 'customer_id = ?', whereArgs: [id]);
    await db.delete('utang_records', where: 'customer_id = ?', whereArgs: [id]);
    await db.delete('customers', where: 'id = ?', whereArgs: [id]);
  }

  /// Records a (possibly partial) payment against a customer's utang balance
  /// and logs it in the utang_payments ledger so both sides can see history.
  Future<void> recordPayment(int customerId, double amount, {String? note}) async {
    final db = await database;
    final maps = await db.query('customers', where: 'id = ?', whereArgs: [customerId]);
    if (maps.isEmpty) return;
    final customer = Customer.fromMap(maps.first);
    final newTotal = (customer.totalUtang - amount).clamp(0, double.infinity);
    final newStatus = newTotal <= 0 ? 'paid' : 'pending';
    final now = DateTime.now();
    await db.update('customers', {
      'total_utang': newTotal,
      'status': newStatus,
      'last_purchase': _formatDate(now),
    }, where: 'id = ?', whereArgs: [customerId]);

    await db.insert('utang_payments', {
      'customer_id': customerId,
      'amount': amount,
      'date': _formatDate(now),
      'note': note,
      'created_at': now.toIso8601String(),
    });
  }

  Future<List<UtangPayment>> getUtangPayments(int customerId) async {
    final db = await database;
    final maps = await db.query('utang_payments',
        where: 'customer_id = ?', whereArgs: [customerId], orderBy: 'created_at DESC');
    return maps.map((m) => UtangPayment.fromMap(m)).toList();
  }

  // ─── UTANG RECORDS ─────────────────────────────────────────────────────────

  Future<List<UtangRecord>> getUtangRecords(int customerId) async {
    final db = await database;
    final maps = await db.query('utang_records',
        where: 'customer_id = ?',
        whereArgs: [customerId],
        orderBy: 'created_at DESC');
    return maps.map((m) => UtangRecord.fromMap(m)).toList();
  }

  /// Adds a new utang record for a customer. Throws [UtangLimitExceededException]
  /// if the customer has a non-zero utang_limit and this would exceed it, unless
  /// [allowOverLimit] is passed (e.g. after the owner confirms an override).
  Future<int> insertUtangRecord(UtangRecord record, {bool allowOverLimit = false}) async {
    final db = await database;
    final maps = await db.query('customers',
        where: 'id = ?', whereArgs: [record.customerId]);
    if (maps.isEmpty) {
      return 0;
    }
    final customer = Customer.fromMap(maps.first);
    final newTotal = customer.totalUtang + record.amount;
    if (!allowOverLimit && customer.utangLimit > 0 && newTotal > customer.utangLimit) {
      throw UtangLimitExceededException(customer.utangLimit, newTotal);
    }

    final id = await db.insert('utang_records', record.toMap());
    await db.update('customers', {
      'total_utang': newTotal,
      'status': 'pending',
      'last_purchase': _formatDate(DateTime.now()),
      'due_date': record.dueDate,
    }, where: 'id = ?', whereArgs: [record.customerId]);
    return id;
  }

  // ─── TRANSACTIONS ──────────────────────────────────────────────────────────

  Future<List<SaleTransaction>> getTransactions() async {
    final db = await database;
    final maps = await db.query('transactions', orderBy: 'created_at DESC');
    final txList = <SaleTransaction>[];
    for (final m in maps) {
      final txId = m['id'] as int;
      final itemMaps = await db.query('transaction_items',
          where: 'transaction_id = ?', whereArgs: [txId]);
      final items = itemMaps.map((i) => TransactionItem.fromMap(i)).toList();
      txList.add(SaleTransaction.fromMap(m, items));
    }
    return txList;
  }

  Future<int> insertTransaction(SaleTransaction tx, List<CartItem> cartItems) async {
    final db = await database;
    return await db.transaction<int>((txn) async {
      final txId = await txn.insert('transactions', tx.toMap());
      for (final item in cartItems) {
        await txn.insert('transaction_items', {
          'transaction_id': txId,
          'product_id': item.product.id,
          'product_name': item.isPiece ? '${item.product.name} (per piece)' : item.product.name,
          'price': item.unitPrice,
          'quantity': item.quantity,
        });
        await _deductStock(txn, item);
      }
      return txId;
    });
  }

  /// Deducts stock for a cart item. Whole-pack sales deduct straight from
  /// `stock`. Per-piece (tingi) sales first eat into any already-open pack's
  /// loose pieces, breaking open a new whole pack from `stock` whenever the
  /// loose pieces run out — mirroring how a store owner actually opens packs.
  Future<void> _deductStock(DatabaseExecutor db, CartItem item) async {
    final maps = await db.query('products', where: 'id = ?', whereArgs: [item.product.id]);
    if (maps.isEmpty) return;
    final product = Product.fromMap(maps.first);

    if (!item.isPiece) {
      final newStock = (product.stock - item.quantity).clamp(0, 999999);
      await db.update('products', {'stock': newStock},
          where: 'id = ?', whereArgs: [item.product.id]);
      return;
    }

    // Per-piece sale: consume from openPackPieces, opening new packs as needed.
    int piecesLeftToSell = item.quantity;
    int openPieces = product.openPackPieces;
    int stock = product.stock;
    final perPack = product.piecesPerPack > 0 ? product.piecesPerPack : 1;

    while (piecesLeftToSell > 0) {
      if (openPieces <= 0) {
        if (stock <= 0) break; // out of stock entirely
        stock -= 1;
        openPieces = perPack;
      }
      final take = piecesLeftToSell < openPieces ? piecesLeftToSell : openPieces;
      openPieces -= take;
      piecesLeftToSell -= take;
    }

    await db.update('products', {
      'stock': stock.clamp(0, 999999),
      'open_pack_pieces': openPieces.clamp(0, 999999),
    }, where: 'id = ?', whereArgs: [item.product.id]);
  }

  // ─── RESTOCKS (supplier purchases / cost tracking) ─────────────────────────

  Future<int> insertRestock(RestockRecord restock) async {
    final db = await database;
    final id = await db.insert('restocks', restock.toMap());
    // Bump stock and remember the latest cost price on the product.
    final maps = await db.query('products', where: 'id = ?', whereArgs: [restock.productId]);
    if (maps.isNotEmpty) {
      final product = Product.fromMap(maps.first);
      await db.update('products', {
        'stock': product.stock + restock.quantity,
        'cost_price': restock.costPerUnit,
      }, where: 'id = ?', whereArgs: [restock.productId]);
    }
    return id;
  }

  Future<List<RestockRecord>> getRestocks({int? productId}) async {
    final db = await database;
    final maps = await db.query('restocks',
        where: productId != null ? 'product_id = ?' : null,
        whereArgs: productId != null ? [productId] : null,
        orderBy: 'created_at DESC');
    return maps.map((m) => RestockRecord.fromMap(m)).toList();
  }

  // ─── E-LOAD / GCASH SALES ───────────────────────────────────────────────────

  Future<int> insertEloadSale(EloadSale sale) async {
    final db = await database;
    return await db.insert('eload_sales', sale.toMap());
  }

  Future<List<EloadSale>> getEloadSales({String? date}) async {
    final db = await database;
    final maps = await db.query('eload_sales',
        where: date != null ? 'date = ?' : null,
        whereArgs: date != null ? [date] : null,
        orderBy: 'created_at DESC');
    return maps.map((m) => EloadSale.fromMap(m)).toList();
  }

  Future<double> getTodayEloadCommission() async {
    final db = await database;
    final today = _formatDate(DateTime.now());
    final result = await db.rawQuery(
        'SELECT COALESCE(SUM(commission), 0) as total FROM eload_sales WHERE date = ?',
        [today]);
    return (result.first['total'] as num?)?.toDouble() ?? 0;
  }

  // ─── DAILY CASH RECONCILIATION ──────────────────────────────────────────────

  /// Expected cash in the drawer for a given date: cash sales total, since
  /// the app only supports cash payments today.
  Future<double> getExpectedCashForDate(String date) async {
    final db = await database;
    final txTotal = await db.rawQuery(
        'SELECT COALESCE(SUM(total), 0) as total FROM transactions WHERE date = ?', [date]);
    final eloadTotal = await db.rawQuery(
        'SELECT COALESCE(SUM(amount), 0) as total FROM eload_sales WHERE date = ? AND type != ?',
        [date, 'gcash_cash_out']);
    final cashOut = await db.rawQuery(
        'SELECT COALESCE(SUM(amount), 0) as total FROM eload_sales WHERE date = ? AND type = ?',
        [date, 'gcash_cash_out']);
    final sales = (txTotal.first['total'] as num?)?.toDouble() ?? 0;
    final loadIn = (eloadTotal.first['total'] as num?)?.toDouble() ?? 0;
    final loadOut = (cashOut.first['total'] as num?)?.toDouble() ?? 0;
    return sales + loadIn - loadOut;
  }

  Future<int> insertCashCount(CashCount count) async {
    final db = await database;
    return await db.insert('cash_counts', count.toMap());
  }

  Future<List<CashCount>> getCashCounts() async {
    final db = await database;
    final maps = await db.query('cash_counts', orderBy: 'created_at DESC');
    return maps.map((m) => CashCount.fromMap(m)).toList();
  }

  // ─── APP SETTINGS (owner PIN lock, etc.) ────────────────────────────────────

  Future<String?> getSetting(String key) async {
    final db = await database;
    final maps = await db.query('app_settings', where: 'key = ?', whereArgs: [key]);
    if (maps.isEmpty) return null;
    return maps.first['value'] as String?;
  }

  Future<void> setSetting(String key, String? value) async {
    final db = await database;
    await db.insert('app_settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ─── PRODUCT SALES REPORTS (best / slow movers) ────────────────────────────

  Future<List<ProductSalesSummary>> getTopProducts({int limit = 5}) async {
    return _getProductSalesSummaries(limit: limit, ascending: false);
  }

  Future<List<ProductSalesSummary>> getSlowProducts({int limit = 5}) async {
    return _getProductSalesSummaries(limit: limit, ascending: true);
  }

  Future<List<ProductSalesSummary>> _getProductSalesSummaries(
      {int limit = 5, bool ascending = false}) async {
    final db = await database;
    final order = ascending ? 'ASC' : 'DESC';
    final maps = await db.rawQuery('''
      SELECT ti.product_name as product_name,
             SUM(ti.quantity) as units_sold,
             SUM(ti.price * ti.quantity) as revenue
      FROM transaction_items ti
      GROUP BY ti.product_name
      ORDER BY units_sold $order
      LIMIT ?
    ''', [limit]);

    // Best-effort emoji lookup by matching product name back to products table.
    final products = await getProducts();
    String emojiFor(String name) {
      final base = name.replaceAll(' (per piece)', '');
      final match = products.where((p) => p.name == base);
      return match.isNotEmpty ? match.first.emoji : '📦';
    }

    return maps
        .map((m) => ProductSalesSummary(
              productName: m['product_name'] as String,
              emoji: emojiFor(m['product_name'] as String),
              unitsSold: (m['units_sold'] as num?)?.toInt() ?? 0,
              revenue: (m['revenue'] as num?)?.toDouble() ?? 0,
            ))
        .toList();
  }

  // ─── DASHBOARD STATS ───────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getDashboardStats() async {
    final db = await database;
    final today = _formatDate(DateTime.now());

    final todaySales = await db.rawQuery(
        'SELECT COALESCE(SUM(total), 0) as total FROM transactions WHERE date = ?',
        [today]);
    final totalProducts = await db.rawQuery(
        'SELECT COUNT(*) as count FROM products');
    final lowStock = await db.rawQuery(
        'SELECT COUNT(*) as count FROM products WHERE stock <= low_stock_threshold');
    final totalUtang = await db.rawQuery(
        'SELECT COALESCE(SUM(total_utang), 0) as total FROM customers WHERE status != "paid"');
    final utangCustomers = await db.rawQuery(
        'SELECT COUNT(*) as count FROM customers WHERE status != "paid"');

    return {
      'todaySales': (todaySales.first['total'] as num?)?.toDouble() ?? 0.0,
      'totalProducts': (totalProducts.first['count'] as int?) ?? 0,
      'lowStockCount': (lowStock.first['count'] as int?) ?? 0,
      'totalUtang': (totalUtang.first['total'] as num?)?.toDouble() ?? 0.0,
      'utangCustomers': (utangCustomers.first['count'] as int?) ?? 0,
    };
  }

  /// Real day-over-day / week-over-week comparisons, replacing hardcoded
  /// fake percentages that used to be shown regardless of actual sales.
  Future<Map<String, dynamic>> getSalesInsights() async {
    final db = await database;
    final now = DateTime.now();

    Future<double> totalForDate(DateTime d) async {
      final rows = await db.rawQuery(
          'SELECT COALESCE(SUM(total), 0) as total FROM transactions WHERE date = ?',
          [_formatDate(d)]);
      return (rows.first['total'] as num?)?.toDouble() ?? 0.0;
    }

    final today = await totalForDate(now);
    final yesterday = await totalForDate(now.subtract(const Duration(days: 1)));

    double thisWeek = 0, lastWeek = 0;
    for (int i = 0; i < 7; i++) {
      thisWeek += await totalForDate(now.subtract(Duration(days: i)));
    }
    for (int i = 7; i < 14; i++) {
      lastWeek += await totalForDate(now.subtract(Duration(days: i)));
    }

    final avgRow = await db.rawQuery('SELECT AVG(total) as avg, COUNT(*) as cnt FROM transactions');
    final avgTransaction = (avgRow.first['avg'] as num?)?.toDouble() ?? 0.0;
    final txCount = (avgRow.first['cnt'] as int?) ?? 0;

    double pctChange(double current, double previous) {
      if (previous <= 0) return current > 0 ? 100 : 0;
      return ((current - previous) / previous) * 100;
    }

    return {
      'today': today,
      'yesterday': yesterday,
      'todayVsYesterdayPct': pctChange(today, yesterday),
      'thisWeek': thisWeek,
      'lastWeek': lastWeek,
      'weekVsWeekPct': pctChange(thisWeek, lastWeek),
      'avgTransaction': avgTransaction,
      'transactionCount': txCount,
    };
  }

  /// Dumps everything into plain maps so the app can write a real backup
  /// file, instead of a "Backup initiated!" button that didn't do anything.
  Future<Map<String, dynamic>> exportAllData() async {
    final db = await database;
    final products = await db.query('products');
    final customers = await db.query('customers');
    final transactions = await db.query('transactions');
    final transactionItems = await db.query('transaction_items');
    final utangRecords = await db.query('utang_records');
    final utangPayments = await db.query('utang_payments');
    final restocks = await db.query('restocks');
    final eloadSales = await db.query('eload_sales');
    final cashCounts = await db.query('cash_counts');

    return {
      'exported_at': DateTime.now().toIso8601String(),
      'products': products,
      'customers': customers,
      'transactions': transactions,
      'transaction_items': transactionItems,
      'utang_records': utangRecords,
      'utang_payments': utangPayments,
      'restocks': restocks,
      'eload_sales': eloadSales,
      'cash_counts': cashCounts,
    };
  }


  Future<List<Map<String, dynamic>>> getWeeklySales() async {
    final db = await database;
    const dayLabels = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    final now = DateTime.now();
    final result = <Map<String, dynamic>>[];

    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final dateLabel = _formatDate(day);
      final rows = await db.rawQuery(
          'SELECT COALESCE(SUM(total), 0) as total FROM transactions WHERE date = ?',
          [dateLabel]);
      final sales = (rows.first['total'] as num?)?.toDouble() ?? 0.0;
      result.add({'day': dayLabels[day.weekday - 1], 'sales': sales});
    }
    return result;
  }

  String _formatDate(DateTime d) {
    final months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  Future close() async {
    final db = await database;
    db.close();
  }
}
