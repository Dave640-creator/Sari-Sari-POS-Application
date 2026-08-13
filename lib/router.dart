import 'package:go_router/go_router.dart';
import 'screens/splash_screen.dart';
import 'screens/pin_lock_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/pos_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/product_management_screen.dart';
import 'screens/add_edit_product_screen.dart';
import 'screens/restock_screen.dart';
import 'screens/inventory_screen.dart';
import 'screens/utang_screen.dart';
import 'screens/add_utang_screen.dart';
import 'screens/customer_profile_screen.dart';
import 'screens/sales_history_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/eload_screen.dart';
import 'screens/cash_count_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/',          builder: (_, __) => const SplashScreen()),
    GoRoute(path: '/pin-lock',  builder: (_, __) => const PinLockScreen()),
    GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
    GoRoute(path: '/pos',       builder: (_, __) => const POSScreen()),
    GoRoute(
      path: '/checkout',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        return CheckoutScreen(
          cartItems: (extra['cartItems'] as List?)?.cast() ?? [],
          totalAmount: (extra['totalAmount'] as num?)?.toDouble() ?? 0.0,
        );
      },
    ),
    GoRoute(path: '/products',     builder: (_, __) => const ProductManagementScreen()),
    GoRoute(path: '/products/add', builder: (_, __) => const AddEditProductScreen()),
    GoRoute(
      path: '/products/edit/:id',
      builder: (_, state) =>
          AddEditProductScreen(productId: int.tryParse(state.pathParameters['id'] ?? '0')),
    ),
    GoRoute(
      path: '/products/restock/:id',
      builder: (_, state) =>
          RestockScreen(productId: int.tryParse(state.pathParameters['id'] ?? '0') ?? 0),
    ),
    GoRoute(path: '/inventory',  builder: (_, __) => const InventoryScreen()),
    GoRoute(path: '/utang',      builder: (_, __) => const UtangScreen()),
    GoRoute(path: '/utang/add',  builder: (_, __) => const AddUtangScreen()),
    // FIX: use path param so no type-cast error
    GoRoute(
      path: '/customer/:id',
      builder: (_, state) =>
          CustomerProfileScreen(customerId: int.tryParse(state.pathParameters['id'] ?? '0') ?? 0),
    ),
    GoRoute(path: '/sales-history', builder: (_, __) => const SalesHistoryScreen()),
    GoRoute(path: '/analytics',     builder: (_, __) => const AnalyticsScreen()),
    GoRoute(path: '/settings',      builder: (_, __) => const SettingsScreen()),
    GoRoute(path: '/eload',         builder: (_, __) => const EloadScreen()),
    GoRoute(path: '/cash-count',    builder: (_, __) => const CashCountScreen()),
  ],
);
