# Contributing to AgriVault

Thank you for contributing to **AgriVault**! Please follow these guidelines to keep the codebase clean, reliable, and well-tested.

## Development Workflow

1. **Branching**
   - Create a feature or fix branch from `main` (e.g., `feat/gst-invoice` or `fix/pdf-hindi-font`).
2. **Code Standards**
   - Follow `package:flutter_lints` configured in [`analysis_options.yaml`](analysis_options.yaml).
   - Keep business logic decoupled from UI widgets inside `lib/services/` and `lib/models/` so it remains unit-testable without platform channels.
   - Use `DatabaseHelper._addColumnIfNotExists` for any new SQLite columns and increment the DB version consistently in `_initDB`, `_onUpgrade`, and `app_metadata`.
   - Maintain per-user isolation: never store user-specific records outside `agrivault_<uid>.db` or `users/<uid>/` cloud paths.
3. **Verification Checklist**
   Before opening a pull request, verify locally:
   ```bash
   flutter pub get
   flutter analyze
   flutter test
   ```
4. **Pull Requests**
   - Summarize the problem solved, schema/UI changes, and tests added.
   - Include screenshots for UI changes (light and dark mode).
