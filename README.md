# VaaniSetu AI — FixLab Android Prototype

A runnable Flutter Android MVP for the Build with Gemini Hackathon. It includes:
- Branded login / demo entry screen
- Merchant dashboard and sample business metrics
- Local ledger with add-entry workflow and persistent demo data
- Live-agent style conversation screen
- Device speech-to-text input and spoken confirmation (where Android speech services are available)
- Explicit confirmation before a voice-parsed transaction is written to the local ledger
- Bill scan, GST and UPI workflow placeholders
- Reports and business insights screen
- VaaniSetu logo asset

## Important prototype scope
This is an **initial runnable prototype**, not a production-ready financial application.
- The conversation parser is a local demo parser, not Gemini.
- `GeminiLiveService` documents the secure integration boundary. Gemini Live native audio, true barge-in, agent tool calling and backend orchestration are **not connected yet**.
- OCR/bill scan, GST filing/calculation, UPI payment-link creation, NBFC/credit integrations and production authentication are placeholders.
- Do not use real customer or financial data in this demo.

The review feedback asks for real-time Gemini Live native audio, interruption support, noisy-shop resilience testing, and explicit spoken confirmation. The current app demonstrates the confirmation interaction and device speech input; the remaining Gemini Live/backend work is listed below.

## Open and run in Android Studio
1. Install Flutter SDK and Android Studio (with Flutter and Dart plugins).
2. Extract the ZIP.
3. Android Studio → **Open** → select the `VaaniSetu_AI_Prototype` folder (the folder containing `pubspec.yaml`).
4. Open the terminal in Android Studio and run:
   ```bash
   flutter doctor
   flutter pub get
   flutter run
   ```
5. Connect an Android phone with USB debugging enabled, or start an Android emulator.

If Android Studio asks to configure the Flutter SDK, set the path to your installed Flutter SDK.

## First run permissions
The app requests microphone permission when you tap the mic. The Live screen offers English, Hindi and Odia locale choices; actual availability and accuracy depend on the Android device's installed speech recognition service. If unavailable, use the text field or **Try sample conversation**.

## Test the prototype
1. Continue to demo from the login screen.
2. On Home, tap **Talk to VaaniSetu** or select **Live AI**.
3. Tap the mic and say: "I sold goods worth 500 rupees through UPI today".
4. Or tap **Try sample conversation**.
5. Review the parsed amount and payment mode.
6. Tap **Confirm & save**. The app then stores the transaction locally.
7. Open **Ledger** to see it.

Try an expense: type `I spent 300 rupees cash on transport`. The parser is intentionally simple; confirm every extracted value.

## Gemini Live implementation plan (next step)
1. Create a small backend (Cloud Run is a good fit) with authenticated endpoints.
2. Store Google credentials only on the backend. Never hardcode a permanent Gemini API key in the APK.
3. Backend creates a short-lived/ephemeral Gemini Live session credential and returns only what the client needs.
4. Flutter connects native audio to Gemini Live using the current supported SDK/transport.
5. Implement agent tools on the backend: `draft_transaction`, `confirm_transaction`, `ledger_summary`, `gst_reference_lookup`, `create_payment_link`.
6. Require an explicit spoken confirmation before any ledger write, GST entry/report generation, payment-link creation or sharing credit data.
7. Log tool calls and confirmation events; enforce merchant-level authorization and idempotency.
8. Test noisy environments: quiet room, fan/traffic, multiple speakers; record extraction accuracy and clarification rate.

## Project structure
```text
lib/
  main.dart
  widgets.dart
  models/transaction.dart
  services/ledger_service.dart
  services/voice_service.dart
  services/gemini_live_service.dart
  screens/
    app_shell.dart
    login_screen.dart
    home_screen.dart
    live_screen.dart
    ledger_screen.dart
    reports_screen.dart
    more_screen.dart
assets/
  vaanisetu_logo.png
android/
  app/src/main/AndroidManifest.xml
```

## Demo credentials
No real login is required. The login screen is a local demo entry form.
