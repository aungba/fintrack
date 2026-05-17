# FinTrack — Feature Specs & Implementation Reference

> Personal Expense Tracker built with Flutter, Drift (SQLite), and BLoC.

---

## Architecture Overview

| Layer | Technology |
|-------|-----------|
| **UI** | Flutter (Material 3), `go_router` |
| **State Management** | `flutter_bloc` / `equatable` |
| **Database** | Drift (SQLite), `sqlite3_flutter_libs` |
| **Charts** | `fl_chart` |
| **Export** | `pdf`, `csv`, `share_plus` |
| **Theming** | Custom `AppColors` + `ThemeBloc` (dark/light toggle) |

```
lib/
├── app/                  # App entry, router, theme
├── core/                 # Theme, services (ExportService)
├── data/
│   ├── database/tables/  # Drift table definitions
│   └── daos/             # Data access objects
└── features/
    ├── accounts/         # Account management
    ├── budgets/          # Budget tracking (NEW)
    ├── categories/       # Category management
    ├── dashboard/        # Home screen
    ├── goals/            # Savings goals (NEW)
    ├── settings/         # Settings, export/import, currencies
    ├── statistics/       # Charts & analytics
    └── transactions/     # Transaction CRUD
```

---

## Feature Inventory

### 1. Dashboard (`/dashboard`)
- **Status**: ✅ Implemented
- Greeting header with time-of-day awareness
- Total balance card (gradient, all accounts aggregated to base currency)
- Quick action buttons: Income / Expense / Transfer
- Monthly summary card with income vs expense progress bar
- Recent transactions list (latest 10)

---

### 2. Transactions (`/transactions`)
- **Status**: ✅ Implemented
- Full transaction list with search & filter
- Add/Edit transaction form (`/transaction/add`, `/transaction/edit/:id`)
- Transaction types: `income`, `expense`, `transfer`
- Multi-currency support per transaction (`exchangeRate` field)
- Category and account association
- Description field (optional)

---

### 3. Accounts (`/accounts`)
- **Status**: ✅ Implemented
- Account types: `cash`, `bank`, `savings`, `credit_card`, `e_wallet`
- Multi-currency accounts (each account linked to a currency)
- Balance tracking (initial balance + transaction deltas)
- Add/Edit forms (`/account/add`, `/account/edit/:id`)
- Archive and delete support

---

### 4. Categories (`/categories`)
- **Status**: ✅ Implemented
- Separate tabs for Expense and Income categories
- Custom emoji icon and color per category
- Sub-category support (`parentId`)
- Budget limit field on category (legacy — superseded by Budgets feature)
- Add/Edit forms (`/category/add`, `/category/edit/:id`)
- Archive and delete support
- Grid layout with visual cards

---

### 5. Statistics (`/statistics`)
- **Status**: ✅ Implemented
- Spending by category (pie/donut chart)
- Monthly trend analysis (bar chart)
- Daily spending breakdown (line chart)
- Date range filtering
- Category filtering

---

### 6. Budgets (`/budgets`) — 🆕 NEW
- **Status**: ✅ Implemented
- **Database**: `budgets` table linked to `categories` via `categoryId`
- **Periods**: Weekly, Monthly, Yearly
- Per-category spending limits with real-time progress tracking
- Visual progress bars with color coding:
  - Category color when within budget
  - Red when over budget
- Percentage badge on each card
- "Remaining" / "Over by" labels
- Add budget form with category chip selector and period toggle
- Long-press to delete
- **Route**: Settings → Budgets → `/budgets`

| Column | Type | Description |
|--------|------|-------------|
| `id` | int (PK) | Auto-increment |
| `categoryId` | int (FK) | References `categories.id` |
| `amount` | real | Budget limit |
| `period` | text | `weekly`, `monthly`, `yearly` |
| `startDate` | datetime | Budget start |
| `endDate` | datetime? | Optional end |
| `isArchived` | bool | Soft delete |

---

### 7. Savings Goals (`/goals`) — 🆕 NEW
- **Status**: ✅ Implemented
- **Database**: `goals` table (standalone)
- Track progress toward named savings targets
- Visual progress bar with percentage overlay
- "Add Funds" dialog to manually increment progress
- Completion badge when `currentAmount >= targetAmount`
- Deadline tracking with "X days left" / "Overdue" labels
- Add goal form with:
  - Live preview card (gradient header)
  - Icon picker (20 emoji options)
  - Color picker (12 color options)
  - Target amount, starting amount, deadline (optional)
- Long-press to delete
- **Route**: Settings → Savings Goals → `/goals`

| Column | Type | Description |
|--------|------|-------------|
| `id` | int (PK) | Auto-increment |
| `name` | text | Goal name |
| `targetAmount` | real | Target savings |
| `currentAmount` | real | Current progress (default 0) |
| `deadlineDate` | datetime? | Optional deadline |
| `icon` | text? | Emoji icon |
| `color` | int? | Color value |
| `isArchived` | bool | Soft delete |

---

### 8. Export & Import (`/export-import`)
- **Status**: ✅ Implemented
- **Export formats**: CSV, JSON, PDF
- PDF uses payslip-style layout with Myanmar font support
- Export includes: accounts, categories, transactions, expense breakdown
- Import from CSV and JSON with category/account/currency matching
- Save to Downloads / Share via system share sheet

---

### 9. Currency Management (`/currencies`)
- **Status**: ✅ Implemented
- 8 seeded currencies (MMK as base)
- Custom exchange rates
- Base currency designation

---

### 10. Settings (`/settings`)
- **Status**: ✅ Implemented
- Management section: Accounts, Categories, **Budgets**, **Savings Goals**, Currencies
- Appearance section: Dark/Light mode toggle
- Data section: Export & Import
- About section

---

## Database Schema (Drift)

**Schema Version**: `2`

| Table | Purpose |
|-------|---------|
| `currencies` | Multi-currency support |
| `accounts` | Financial accounts |
| `categories` | Income/Expense categories |
| `transactions` | All financial transactions |
| `budgets` | Per-category spending limits |
| `goals` | Savings targets |

**Migration**: v1 → v2 adds `budgets` and `goals` tables.

---

## Navigation Map

```
/dashboard (ShellRoute — Bottom Nav)
/transactions (ShellRoute — Bottom Nav)
/statistics (ShellRoute — Bottom Nav)
/settings (ShellRoute — Bottom Nav)
  ├── /accounts → /account/add, /account/edit/:id
  ├── /categories → /category/add, /category/edit/:id
  ├── /budgets → /budget/add
  ├── /goals → /goal/add
  ├── /currencies
  └── /export-import
/transaction/add?type=expense|income|transfer
/transaction/edit/:id
```

---

## Planned Features (Not Yet Implemented)

| Feature | Description |
|---------|-------------|
| **Cloud Sync** | Google Drive backup/restore of SQLite database |
| **Biometric Lock** | FaceID/TouchID app lock via `local_auth` |
| **Recurring Transactions** | Auto-log subscriptions and bills |
| **Receipt OCR** | Camera-based receipt scanning |
| **Multi-Currency Conversion** | Real-time exchange rate API |
| **Tags** | Cross-category labeling system |
