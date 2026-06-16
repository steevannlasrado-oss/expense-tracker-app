# Security

## OWASP Top 10 Compliance

This app addresses key OWASP security concerns for offline applications:

1. **Injection** — Parameterized SQL queries prevent injection attacks
2. **Broken Access Control** — Local-only data with no remote access
3. **Cryptographic Failures** — Device-level encryption for database and files
4. **Insecure Design** — Minimal attack surface (offline-first architecture)
5. **Security Misconfiguration** — No exposed debug endpoints or services
6. **Vulnerable Components** — Regular dependency updates via `flutter pub upgrade`
7. **Authentication Failures** — No authentication required (local app)
8. **Data Integrity** — Checksums on backup files
9. **Logging Failures** — No sensitive data in logs
10. **SSRF** — No server-side requests (fully offline)

## Security Measures

- **SQL Injection Prevention:** All database queries use parameterized statements
- **Input Validation:** All user inputs are validated before processing
- **No Network Transmission:** All data stays on device
- **No External API Calls:** The app does not communicate with any server
- **No Analytics/Tracking:** No third-party analytics or tracking SDKs
- **Code Obfuscation:** Enabled in release builds via Flutter's built-in obfuscation
- **Permission Rate Limiting:** 2-second cooldown between permission requests

## CSV Import Validation

- Header validation (expected columns: Date, Title, Type, Amount, Category, Account, Payment Method, Notes)
- Amount validation (must be positive number)
- Date validation (multiple format support with fallback)
- Duplicate detection (title + amount + date match)
- Auto-creation of missing categories, accounts, payment types

## Data Protection

- All data stored in local SQLite database
- Backups are ZIP files (JSON + SQLite + attachments)
- No encryption on backups yet (planned for future release)
- Device-level encryption protects data at rest

## Reporting Security Issues

If you discover a security vulnerability, please report it via [GitHub Issues](https://github.com/steevannlasrado-oss/expense-tracker-app/issues).

**Please do not report security vulnerabilities publicly.** Instead, create a private issue or wait until the repository supports private reporting.