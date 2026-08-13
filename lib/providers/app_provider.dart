import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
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
  bool _darkMode = false;
  bool _notificationsEnabled = true;

  List<Product> get products => _products;
  List<Customer> get customers => _customers;
  List<SaleTransaction> get transactions => _transactions;
  Map<String, dynamic> get dashboardStats => _dashboardStats;
  bool get loading => _loading;
  bool get darkMode => _darkMode;
  bool get notificationsEnabled => _notificationsEnabled;

  Future<void> init() async {
    _loading = true;
    notifyListeners();
    final darkModeSetting = await _db.getSetting('dark_mode');
    final notifSetting = await _db.getSetting('notifications_enabled');
    _darkMode = darkModeSetting == 'true';
    _notificationsEnabled = notifSetting != 'false'; // default on
    await Future.wait([
      loadProducts(),
      loadCustomers(),
      loadTransactions(),
      loadDashboardStats(),
    ]);
    _loading = false;
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    notifyListeners();
    await _db.setSetting('dark_mode', value ? 'true' : 'false');
  }

  Future<void> setNotificationsEnabled(bool value) async {
    _notificationsEnabled = value;
    notifyListeners();
    await _db.setSetting('notifications_enabled', value ? 'true' : 'false');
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

  Future<void> deleteCustomer(int id) async {
    await _db.deleteCustomer(id);
    await loadCustomers();
    await loadDashboardStats();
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

  Future<String?> getSetting(String key) async => await _db.getSetting(key);
  Future<void> setSetting(String key, String value) async => await _db.setSetting(key, value);

  /// Writes a real JSON backup of everything (products, customers,
  /// transactions, utang, restocks, etc.) to app storage and returns the
  /// saved file path, or null on failure.
  Future<String?> exportBackup() async {
    try {
      final data = await _db.exportAllData();
      final docsDir = await getApplicationDocumentsDirectory();
      final backupsDir = Directory('${docsDir.path}/backups');
      if (!await backupsDir.exists()) {
        await backupsDir.create(recursive: true);
      }
      final fileName = 'sari_sari_backup_${DateTime.now().millisecondsSinceEpoch}.json';
      final file = File('${backupsDir.path}/$fileName');
      await file.writeAsString(jsonEncode(data));
      return file.path;
    } catch (_) {
      return null;
    }
  }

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

  Future<Map<String, dynamic>> getSalesInsights() async {
    return await _db.getSalesInsights();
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
