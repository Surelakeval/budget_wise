# 💰 BudgetWise — Flutter Budget + Alert System

A production-ready Flutter app for tracking expenses, setting budgets, and receiving smart spending alerts. Built with clean architecture, offline-first strategy, and Firebase cloud sync.

---

## ✨ Features

| Feature | Status |
|---|---|
| Add / Edit / Delete expenses | ✅ |
| Category-wise expense tracking | ✅ |
| Monthly budget setting | ✅ |
| 80% + 100% budget alerts | ✅ |
| Pie chart (category breakdown) | ✅ |
| Bar chart (monthly trend) | ✅ |
| Offline-first with SQLite | ✅ |
| Firebase Firestore sync | ✅ |
| Firebase Auth (email + guest) | ✅ |
| Dark mode | ✅ |
| Export to CSV | ✅ |
| Smart savings suggestions | ✅ |
| Swipe-to-delete expenses | ✅ |
| Category filter + search | ✅ |

---

## 🏗 Architecture

```
budget_alert_app/
├── lib/
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_constants.dart      ← strings, keys, thresholds
│   │   │   └── app_theme.dart          ← light + dark Material3 theme
│   │   ├── errors/
│   │   │   └── failures.dart           ← domain failures + exceptions
│   │   ├── network/
│   │   │   └── network_info.dart       ← connectivity abstraction
│   │   └── utils/
│   │       ├── app_utils.dart          ← formatters, extensions
│   │       └── notification_service.dart ← local notification logic
│   │
│   ├── data/                           ← DATA LAYER
│   │   ├── datasources/
│   │   │   ├── local/
│   │   │   │   └── local_database.dart ← SQLite (sqflite)
│   │   │   └── remote/
│   │   │       └── firebase_datasource.dart ← Firestore
│   │   ├── models/
│   │   │   ├── expense_model.dart      ← SQLite ↔ Firestore serialization
│   │   │   └── budget_model.dart
│   │   └── repositories/
│   │       ├── expense_repository_impl.dart ← offline-first logic
│   │       └── budget_repository_impl.dart
│   │
│   ├── domain/                         ← DOMAIN LAYER (pure Dart)
│   │   ├── entities/
│   │   │   ├── expense.dart
│   │   │   └── budget.dart
│   │   └── repositories/
│   │       ├── expense_repository.dart ← abstract contracts
│   │       ├── budget_repository.dart
│   │       └── auth_repository.dart
│   │
│   ├── presentation/                   ← PRESENTATION LAYER
│   │   ├── providers/
│   │   │   └── providers.dart          ← Riverpod DI + state
│   │   ├── screens/
│   │   │   ├── auth/auth_screen.dart
│   │   │   ├── dashboard/dashboard_screen.dart
│   │   │   ├── expenses/
│   │   │   │   ├── add_expense_screen.dart
│   │   │   │   └── expenses_list_screen.dart
│   │   │   ├── budget/set_budget_screen.dart
│   │   │   ├── analytics/analytics_screen.dart
│   │   │   ├── settings/settings_screen.dart
│   │   │   └── main_shell.dart         ← bottom nav scaffold
│   │   └── widgets/
│   │       ├── common/app_shimmer.dart
│   │       ├── charts/
│   │       │   ├── budget_ring_chart.dart
│   │       │   └── category_pie_chart.dart
│   │       └── expense_card/expense_list_tile.dart
│   │
│   └── main.dart                       ← app entry point
│
├── android/app/src/main/
│   └── AndroidManifest.xml
└── pubspec.yaml
```

### Architecture Pattern: **MVVM + Repository + Clean Architecture**

```
UI (Screens/Widgets)
       ↕
Riverpod Providers (ViewModel layer)
       ↕
Repository Interface (Domain)
       ↕
Repository Impl (Data) → Local DB  (offline-first)
                       → Firebase  (sync when online)
```

---

## 🚀 Setup Instructions

### 1. Clone & Install
```bash
git clone <repo_url>
cd budget_alert_app
flutter pub get
```

### 2. Firebase Setup
```bash
# Install FlutterFire CLI
dart pub global activate flutterfire_cli

# Configure Firebase project
flutterfire configure
```

This generates `lib/firebase_options.dart`. Then in `main.dart`, uncomment:
```dart
await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
```

### 3. Firestore Security Rules
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

### 4. Run
```bash
flutter run
```

---

## 📱 Key Screens

| Screen | Description |
|---|---|
| **Auth** | Email login, signup, guest mode |
| **Dashboard** | Budget ring, spending summary, quick actions, recent expenses |
| **Expenses List** | Full list with search, category filters, date grouping, swipe-delete |
| **Add/Edit Expense** | Amount input, category grid (10 categories), date picker, note |
| **Set Budget** | Budget input with preset amounts, alert preview |
| **Analytics** | Pie chart + bar chart + smart savings suggestions |
| **Settings** | Theme toggle, export CSV, cloud sync, clear data |

---

## 🔔 Alert System

Budget alerts fire automatically after every expense save:

```
Spending < 80%   →  Green  (healthy)
Spending ≥ 80%   →  Amber  ⚠️  Warning notification
Spending ≥ 100%  →  Red    🚨  Exceeded notification
```

Notifications are delivered via **flutter_local_notifications** immediately after an expense pushes the total over a threshold.

---

## 🗄 Offline-First Strategy

```
User adds expense
       ↓
Save to SQLite immediately  ← UI updates instantly
       ↓
Online?  Yes → Sync to Firestore  →  Mark as synced
         No  → Flag is_synced=0
                    ↓
               Next app open with internet
                    ↓
               syncPendingExpenses() batch-uploads all pending
```

---

## 🔧 State Management

All state is managed through **Riverpod**:

| Provider | Purpose |
|---|---|
| `expensesProvider` | AsyncValue\<List\<Expense\>\> for current month |
| `budgetSummaryProvider` | Budget + spending stats |
| `monthlyTrendProvider` | 6-month bar chart data |
| `selectedMonthProvider` | Month being viewed |
| `themeModeProvider` | Dark/light preference |
| `isOnlineProvider` | Live connectivity stream |
| `currentUserIdProvider` | Auth state |

---

## 📦 Key Dependencies

```yaml
flutter_riverpod: ^2.4.9     # State management
sqflite: ^2.3.0              # Local database
cloud_firestore: ^4.14.0     # Remote sync
fl_chart: ^0.66.2            # Charts
flutter_local_notifications  # Budget alerts
flutter_animate: ^4.5.0      # Smooth animations
google_fonts: ^6.1.0         # Sora + DM Sans typography
dartz: ^0.10.1               # Either<Failure, T> pattern
share_plus: ^7.2.2           # CSV export
```

---

## 🎨 Design System

- **Primary**: `#00C896` (green) — healthy spending
- **Warning**: `#FFB347` (amber) — approaching limit
- **Danger**: `#FF5757` (red) — exceeded
- **Typography**: Sora (display/headings) + DM Sans (body)
- **Dark-first** design with full light mode support
- Material 3 with custom color scheme

---

## 🧪 Testing

```bash
# Unit tests
flutter test test/unit/

# Widget tests
flutter test test/widget/

# Integration tests
flutter test integration_test/
```

---

## 📄 License

MIT License — free to use and modify.
