# Expense Tracker App

Offline-first personal expense tracker built with Flutter. No cloud, no tracking, no ads. Your financial data stays on your device.

## Screenshots

![Home Screen](ScreenShot/Screenshot%202026-06-19%20005436.png)

![Transaction List](ScreenShot/Screenshot%202026-06-19%20005521.png)

![Add Transaction](ScreenShot/Screenshot%202026-06-19%20005623.png)

![Charts](ScreenShot/Screenshot%202026-06-19%20005735.png)

![Settings](ScreenShot/Screenshot%202026-06-19%20005841.png)

## Download

Get the latest release from [GitHub Releases](https://github.com/steevannlasrado-oss/expense-tracker-app/releases).

**APK Variants (choose one for your device):**

| APK | Architecture | Size | Device |
|-----|-------------|------|--------|
| `app-arm64-v8a-release.apk` | arm64-v8a | ~25 MB | Most modern phones (2018+) |
| `app-armeabi-v7a-release.apk` | armeabi-v7a | ~20 MB | Older 32-bit phones |
| `app-x86_64-release.apk` | x86_64 | ~25 MB | Emulators, some tablets |

**How to check your device architecture:**
- Go to Settings → About Phone → check processor/CPU info
- Or use an app like "Droid Hardware Info"
- Most phones made after 2018 use **arm64-v8a**

**App Bundle (AAB):** `app-release.aab` — for Google Play Store submission.

> Previous single APK was ~81 MB. Split APKs are ~20-25 MB each — **70% smaller** download.

## Features

- **100% Offline** — All data stored locally on your device. No internet required.
- **Accounts** — Manage multiple accounts (Cash, Bank, Credit Card, etc.)
- **Categories** — 79 pre-built categories (14 income + 65 expense)
- **Payment Types** — Cash, Card, UPI, Net Banking, and more
- **Transactions** — Add income, expenses, and transfers
- **Recurring Transactions** — Auto-generate transactions on schedule
- **Budgets** — Set monthly budgets per category
- **Events** — Group transactions by events or trips
- **Models** — Create templates for quick transaction entry
- **Attachments** — Attach images and PDFs to transactions
- **Backup & Restore** — ZIP backup with JSON + SQLite + attachments
- **Export** — CSV and PDF export with scheduled options
- **Charts** — Visual breakdown of income and expenses
- **Multi-Currency** — 30+ currencies supported
- **GDPR/CCPA Compliant** — Privacy by design, all data local

## Tech Stack

- **Framework:** Flutter 3.x
- **Language:** Dart
- **Database:** SQLite (sqflite)
- **State Management:** Provider
- **Min SDK:** Android 8.0 (API 26)
- **Target SDK:** Android 14 (API 34)

## Setup

### Prerequisites

- Flutter SDK 3.x+
- Android Studio or VS Code
- Android SDK

### Installation

```bash
# Clone the repository
git clone https://github.com/steevannlasrado-oss/expense-tracker-app.git

# Navigate to project
cd expense-tracker-app

# Install dependencies
flutter pub get

# Run the app
flutter run

# Build release APK (split by architecture for smaller size)
flutter build apk --release --split-per-abi
```

## Project Structure

```
lib/
├── main.dart                    # App entry point
├── database/                    # SQLite database helpers
├── models/                      # Data models (Transaction, Account, etc.)
├── providers/                   # State management (Provider pattern)
├── screens/                     # UI screens
├── services/                    # Business logic services
├── utils/                       # Utilities (validators, formatters)
└── widgets/                     # Reusable widgets
```

## Compliance

- **GDPR** — All data stored locally. User can export/delete all data.
- **CCPA** — No data sold or shared. Full user control.
- **OWASP Top 10** — Parameterized queries, input validation, no server exposure.

## Security

- All data stored in local SQLite database
- No network permissions required
- No analytics or tracking SDKs
- No external API calls
- Optional encrypted backups
- Input validation on all user inputs
- Parameterized SQL queries (injection prevention)

## Support

For bug reports and feature requests, please use [GitHub Issues](https://github.com/steevannlasrado-oss/expense-tracker-app/issues).

## License

This project is licensed under the MIT License — see [LICENSE](LICENSE) for details.

## Trademark

Expense Tracker, its logo, and all related names are trademarks. See [TRADEMARK_NOTICE](TRADEMARK_NOTICE.md) for details.