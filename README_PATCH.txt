# VaaniSetu Date Ledger + Gemini Live patch

This patch updates the existing Flutter project in place. It retains the SharedPreferences key `vaanisetu_transactions_v1` and reads old transaction JSON without requiring customerName/description.

## Files
- `lib/models/transaction.dart`
- `lib/services/ledger_service.dart`
- `lib/screens/ledger_screen.dart`
- `lib/screens/reports_screen.dart`
- `lib/screens/live_screen.dart`
- `lib/services/gemini_live_service.dart`
- `backend/app/gemini_live.py`
- `backend/app/main.py`

## Important
Customer/supplier name and description are optional. Sale/expense, amount and payment mode are required before the confirmation button is enabled. A Live input transcript is sent through the same local transaction review flow as Demo Mode. Saving still occurs only through `LedgerService.addTransaction()` after explicit app confirmation.

The Live WebSocket receives `?language=hi_IN` or `?language=en_IN` and uses a language-specific system instruction before the Gemini session starts.
