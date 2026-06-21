# Expense Tracker App

[![Version](https://img.shields.io/badge/version-1.2.0-blue.svg)](https://github.com/steevannlasrado-oss/expense-tracker-app/releases)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Android-orange.svg)](https://github.com/steevannlasrado-oss/expense-tracker-app/releases)

Offline-first personal expense tracker built with Flutter. No cloud, no tracking, no ads. Your financial data stays on your device.

## Screenshots

![Dashboard](assets/screenshots/screenshot-main.png)

![Transaction List](assets/screenshots/screenshot-list.png)

## Download

**Latest Release: v1.2.0**

| File | Size | Description |
|------|------|-------------|
| [app-release.apk](https://github.com/steevannlasrado-oss/expense-tracker-app/releases/download/v1.2.0/app-release.apk) | 77 MB | Universal — all devices |
| [app-arm64-v8a-release.apk](https://github.com/steevannlasrado-oss/expense-tracker-app/releases/download/v1.2.0/app-arm64-v8a-release.apk) | 28 MB | Modern phones (2018+) |
| [app-armeabi-v7a-release.apk](https://github.com/steevannlasrado-oss/expense-tracker-app/releases/download/v1.2.0/app-armeabi-v7a-release.apk) | 25 MB | Older 32-bit phones |
| [app-x86_64-release.apk](https://github.com/steevannlasrado-oss/expense-tracker-app/releases/download/v1.2.0/app-x86_64-release.apk) | 31 MB | Emulators & tablets |

> 💡 **Tip:** Most phones made after 2018 use **arm64-v8a**. Using the split APK gives you a **70% smaller** download.

[View all releases](https://github.com/steevannlasrado-oss/expense-tracker-app/releases)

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