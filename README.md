# Sari-Sari POS — Flutter

A complete Flutter conversion of the Sari-Sari Store POS React/TypeScript UI.

## 📱 Screens

| Screen | Route | Description |
|--------|-------|-------------|
| Splash | `/` | Animated loading screen, auto-navigates after 2 s |
| Login | `/login` | Password + PIN tab login |
| Dashboard | `/dashboard` | Summary cards, quick actions, sales overview |
| POS | `/pos` | Product grid, cart, favorites filter |
| Checkout | `/checkout` | Order summary, cash input, digital receipt |
| Product Management | `/products` | Search, edit, delete products |
| Add/Edit Product | `/products/add` `/products/edit/:id` | Form with image upload placeholder |
| Inventory | `/inventory` | Stock status with low-stock alerts |
| Utang Records | `/utang` | Customer credit list with status filter |
| Add Utang | `/utang/add` | Credit entry form with date picker |
| Customer Profile | `/customer/:id` | Payment & purchase history |
| Sales History | `/sales-history` | Transaction log with search |
| Analytics | `/analytics` | Bar chart + insights + top products |
| Settings | `/settings` | Store info, preferences, logout |

## 🛠 Setup

### Prerequisites
- Flutter SDK ≥ 3.0.0
- Dart ≥ 3.0.0

### Install & Run

```bash
flutter pub get
flutter run
```

### Build APK

```bash
flutter build apk --release
```

### Build iOS

```bash
flutter build ios --release
```

## 📦 Key Dependencies

| Package | Purpose |
|---------|---------|
| `go_router` | Declarative routing |
| `fl_chart` | Bar chart on Analytics screen |
| `intl` | Date/number formatting |
| `shared_preferences` | Local persistence (ready to wire up) |

## 🗂 Project Structure

```
lib/
├── main.dart              # App entry point
├── router.dart            # go_router configuration
├── theme.dart             # AppTheme colours & Material theme
├── models/
│   └── models.dart        # Product, Customer, Transaction + SampleData
├── widgets/
│   └── bottom_nav.dart    # Shared bottom navigation bar
└── screens/
    ├── splash_screen.dart
    ├── login_screen.dart
    ├── dashboard_screen.dart
    ├── pos_screen.dart
    ├── checkout_screen.dart
    ├── product_management_screen.dart
    ├── add_edit_product_screen.dart
    ├── inventory_screen.dart
    ├── utang_screen.dart
    ├── add_utang_screen.dart
    ├── customer_profile_screen.dart
    ├── sales_history_screen.dart
    ├── analytics_screen.dart
    └── settings_screen.dart
```

## 🎨 Design Notes

- **Color palette**: Emerald green primary (`#10B981`) matching the original React UI
- **Cards**: Rounded corners (16 dp), subtle shadows
- **Gradients**: Each major section has a distinct header gradient
- **Typography**: Material 3 defaults
- All mock data lives in `SampleData` inside `models.dart` — replace with real API calls when ready.
