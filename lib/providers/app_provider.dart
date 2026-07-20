import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

class AppProvider extends ChangeNotifier {
  final _db = DatabaseHelper.instance;
  DatabaseHelper get db => _db;

  List<Product> _products = [];
  List<Customer> _customers = [];
  List<SaleTransaction> _transactions = [];
  Map<String, dynamic> _dashboardStats = {};
  bool _loading = false;

  List<Product> get products => _products;
  List<Customer> get customers => _customers;
  List<SaleTransaction> get transactions => _transactions;
  Map<String, dynamic> get dashboardStats => _dashboardStats;
  bool get loading => _loading;

  Future<void> init() async {
    _loading = true;
    notifyListeners();
    await Future.wait([
      loadProducts(),
      loadCustomers(),
      loadTransactions(),
      loadDashboardStats(),
    ]);
    _loading = false;
    notifyListeners();
  }

  Future<void> loadProducts() async {
    _products = await _db.getProducts();
    notifyListeners();
  }

  Future<void> loadCustomers() async {
    _customers = await _db.getCustomers();
    notifyListeners();
  }

  Future<void> loadTransactions() async {
    _transactions = await _db.getTransactions();
    notifyListeners();
  }

  Future<void> loadDashboardStats() async {
    _dashboardStats = await _db.getDashboardStats();
    notifyListeners();
  }

  // ─── Products ────────────────────────────────────────────────────────────

  Future<void> addProduct(Product product) async {
    await _db.insertProduct(product);
    await loadProducts();
    await loadDashboardStats();
  }

  Future<void> updateProduct(Product product) async {
    await _db.updateProduct(product);
    await loadProducts();
  }

  Future<void> deleteProduct(int id) async {
    await _db.deleteProduct(id);
    await loadProducts();
    await loadDashboardStats();
  }

  // ─── Customers ───────────────────────────────────────────────────────────

  Future<Customer?> getCustomerById(int id) async {
    return await _db.getCustomerById(id);
  }

  Future<void> addCustomer(Customer customer) async {
    await _db.insertCustomer(customer);
    await loadCustomers();
    await loadDashboardStats();
  }

  Future<void> updateCustomer(Customer customer) async {
    await _db.updateCustomer(customer);
    await loadCustomers();
  }

  Future<void> recordPayment(int customerId, double amount, {String? note}) async {
    await _db.recordPayment(customerId, amount, note: note);
    await loadCustomers();
    await loadDashboardStats();
  }

  Future<List<UtangPayment>> getUtangPayments(int customerId) async {
    return await _db.getUtangPayments(customerId);
  }

  // ─── Utang Records ───────────────────────────────────────────────────────

  Future<List<UtangRecord>> getUtangRecords(int customerId) async {
    return await _db.getUtangRecords(customerId);
  }

  /// Throws [UtangLimitExceededException] if this would push the customer
  /// over their set credit limit and [allowOverLimit] is false, so the UI
  /// can show a confirmation dialog before retrying with the override.
  Future<void> addUtangRecord(UtangRecord record, {bool allowOverLimit = false}) async {
    await _db.insertUtangRecord(record, allowOverLimit: allowOverLimit);
    await loadCustomers();
    await loadDashboardStats();
  }

  // ─── Restocks (supplier purchases / margin tracking) ─────────────────────

  Future<void> addRestock(RestockRecord restock) async {
    await _db.insertRestock(restock);
    await loadProducts();
  }

  Future<List<RestockRecord>> getRestocks({int? productId}) async {
    return await _db.getRestocks(productId: productId);
  }

  // ─── E-load / GCash ────────────────────────────────────────────────────────

  Future<void> addEloadSale(EloadSale sale) async {
    await _db.insertEloadSale(sale);
    notifyListeners();
  }

  Future<List<EloadSale>> getEloadSales({String? date}) async {
    return await _db.getEloadSales(date: date);
  }

  // ─── Daily cash reconciliation ──────────────────────────────────────────────

  Future<double> getExpectedCashForToday() async {
    final today = _todayLabel();
    return await _db.getExpectedCashForDate(today);
  }

  Future<void> addCashCount(CashCount count) async {
    await _db.insertCashCount(count);
    notifyListeners();
  }

  Future<List<CashCount>> getCashCounts() async {
    return await _db.getCashCounts();
  }

  // ─── Owner PIN lock ──────────────────────────────────────────────────────

  static const _pinSettingKey = 'owner_pin';

  Future<bool> hasPin() async {
    final pin = await _db.getSetting(_pinSettingKey);
    return pin != null && pin.isNotEmpty;
  }

  Future<void> setPin(String pin) async {
    await _db.setSetting(_pinSettingKey, pin);
  }

  Future<void> clearPin() async {
    await _db.setSetting(_pinSettingKey, null);
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _db.getSetting(_pinSettingKey);
    return stored != null && stored == pin;
  }

  // ─── Sales reports (best / slow movers) ─────────────────────────────────────

  Future<List<ProductSalesSummary>> getTopProducts({int limit = 5}) async {
    return await _db.getTopProducts(limit: limit);
  }

  Future<List<ProductSalesSummary>> getSlowProducts({int limit = 5}) async {
    return await _db.getSlowProducts(limit: limit);
  }

  String _todayLabel() {
    final now = DateTime.now();
    final months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  // ─── Transactions ────────────────────────────────────────────────────────

  Future<void> completeTransaction({
    required List<CartItem> cartItems,
    required double total,
    required double cashReceived,
  }) async {
    final now = DateTime.now();
    final months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    final dateStr = '${months[now.month - 1]} ${now.day}, ${now.year}';
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final ampm = now.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour:${now.minute.toString().padLeft(2, '0')} $ampm';
    final receiptNo = 'RCP-${now.millisecondsSinceEpoch.toString().substring(5)}';

    final tx = SaleTransaction(
      receiptNo: receiptNo,
      date: dateStr,
      time: timeStr,
      total: total,
      cashReceived: cashReceived,
      changeAmount: cashReceived - total,
      createdAt: now.toIso8601String(),
    );

    await _db.insertTransaction(tx, cartItems);
    await Future.wait([
      loadTransactions(),
      loadProducts(),
      loadDashboardStats(),
    ]);
  }
}
