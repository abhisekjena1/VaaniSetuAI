# VaaniSetu AI

**A voice-first bookkeeping assistant prototype for small businesses and MSMEs.**

VaaniSetu AI is an Android application built with Flutter and a Python/FastAPI backend. It explores a conversational way for small merchants to record and review business activity, combining a local transaction ledger with Google Gemini Live voice interaction and AI-assisted bill-image extraction.

The project is an independently developed prototype. It is intended for experimentation, demonstrations and feedback—not production accounting, tax filing or payment processing.

## What the prototype includes

### Gemini Live voice conversation

- The Flutter app streams microphone audio to the FastAPI backend over a WebSocket connection.
- The backend connects to Google Gemini Live and relays audio responses and transcription events to the app.
- The current voice experience supports English and Hindi session selection.
- Transcribed utterances can be interpreted by the app's transaction-draft workflow. The user reviews the draft and explicitly confirms before it is saved to the local ledger.
- The app handles Gemini Live interruption events and manages microphone/audio playback for turn-taking.

**Important implementation boundary:** Gemini Live provides the conversational audio interaction. Transaction-field extraction and the save/confirmation workflow are still application-side prototype logic; this is not an autonomous Gemini tool-calling accounting agent.

### Local ledger and transaction workflow

- Record income and expenses with amount, description/category and payment mode.
- Review saved transaction history.
- Persist ledger records locally on the Android device using SharedPreferences.
- Seed demonstration entries on first use when no ledger data exists.

Ledger data is local to the device. There is currently no account-based cloud synchronisation or multi-device ledger backend.

### Daily Briefing

- Calculates today's sales, expenses, net activity and payment-mode totals from saved ledger entries.
- Reads the briefing aloud using Android text-to-speech in English or Hindi.
- The figures are calculated from the local ledger; they are not generated or estimated by an AI model.

### Bill scanning

- Capture a bill with the device camera or select an image from the gallery.
- Send the image to the FastAPI `/bill-scan` endpoint.
- The backend submits the image to Gemini for extraction of visible merchant, date, invoice, line-item, subtotal, tax and total information.
- Display the extraction as a review preview.

This is an AI-assisted extraction preview. It does not automatically create a ledger entry, validate a tax invoice or guarantee OCR accuracy.

### GST and business records workspace

- Summarises recorded sales and expenses from the local ledger.
- Displays net business activity, transaction count and recent entries.
- Copies ledger records as CSV for further review.

This is a records-viewing utility only. GST rate determination, tax liability, input tax credit calculations, GST return preparation and filing are **not implemented**.

### Other prototype screens

- Demo login / merchant profile entry.
- Home dashboard and business overview.
- Reports and summaries based on local ledger data.
- UPI intent workflow that can open a compatible installed UPI app with a prefilled payment request.

The UPI workflow does not process payments, verify payment status or create a provider-backed payment link. The login is a local demo entry flow, not production authentication.

## Technology

| Area | Technologies |
|---|---|
| Android application | Flutter, Dart |
| Backend API | Python, FastAPI, Uvicorn |
| Conversational voice AI | Google Gemini Live API |
| Bill-image extraction | Google Gemini API |
| App-to-backend communication | HTTP REST and WebSocket |
| Microphone capture / audio | `record`, PCM audio streaming, `audio_stream_player` |
| Local persistence | SharedPreferences |
| Text-to-speech | `flutter_tts` |
| Image capture | `image_picker` |

## Architecture at a glance

```text
Android device
┌───────────────────────────────────────────────┐
│ Flutter application                           │
│                                               │
│  Home / Live AI / Ledger / Reports / More     │
│       │                 │                     │
│       │                 └── Local ledger      │
│       │                     (SharedPreferences)│
└───────┼───────────────────────────────────────┘
        │ HTTP: bill image / API requests
        │ WebSocket: live PCM audio and events
        ▼
┌───────────────────────────────────────────────┐
│ Python FastAPI backend                        │
│                                               │
│  /bill-scan       /health      /ws/live        │
└───────┬───────────────────────────┬───────────┘
        │ Gemini image/text         │ Gemini Live
        ▼                           ▼
┌───────────────────────────────────────────────┐
│ Google Gemini APIs                            │
└───────────────────────────────────────────────┘
```

## Repository layout

```text
.
├── android/                  # Android project and app configuration
├── assets/                   # App assets
├── backend/
│   ├── app/
│   │   ├── main.py           # FastAPI routes, bill scan and WebSocket route
│   │   ├── gemini_live.py    # Gemini Live backend session
│   │   └── live_smoke_test.py
│   └── requirements.txt
├── lib/
│   ├── models/               # Transaction model
│   ├── screens/              # Flutter screens
│   ├── services/             # Ledger, voice and Gemini Live services
│   ├── main.dart
│   └── widgets.dart
├── pubspec.yaml
├── pubspec.lock
├── README.md
└── LICENSE
```

## Run locally

### Prerequisites

- Flutter SDK and Dart SDK compatible with the constraints in `pubspec.yaml`.
- Android Studio / Android SDK or a USB-debugging-enabled Android device.
- Python 3 and pip.
- A Google Gemini API key with access to the Gemini APIs used by the backend.

### 1. Clone and install Flutter dependencies

```bash
git clone https://github.com/abhisekjena1/VaaniSetuAI.git
cd VaaniSetuAI
flutter pub get
```

### 2. Configure the backend

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

Create `backend/.env`:

```env
GEMINI_API_KEY=your_gemini_api_key
```

Keep this file private. Do not commit it, paste it into issue reports, or embed the key in the Android application.

Start the backend from the `backend` directory:

```bash
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

### 3. Point the Android app to your backend

For local-device development, the phone and computer must be able to reach each other over the network. Update the development backend address in both locations before running the app:

- `lib/screens/more_screen.dart` — HTTP backend base URL used by bill scan and backend health checks.
- `lib/screens/live_screen.dart` — WebSocket backend URL used by Gemini Live.

Replace the development IP address with the reachable IP address or hostname of your backend. Do not use a private LAN address for a publicly distributed build.

### 4. Run the Flutter app

From the repository root, in a separate terminal:

```bash
flutter run
```

Grant microphone and camera permissions when prompted. The phone must be able to reach the backend for Gemini Live and bill scanning.

## Configuration and security notes

- The Gemini API key belongs on the backend in `backend/.env`; never commit it or package it in the APK.
- The current prototype uses a configurable development backend address in the Flutter source. A production deployment should use HTTPS/WSS and an appropriate secret/session design.
- Ledger records are stored locally and are not protected by a production-grade account, authorisation or encrypted cloud-storage system.
- Do not use real customer, payment or sensitive financial data in this prototype.
- Before production use, add authentication, authorisation, secure transport, privacy/retention controls, auditability, robust validation and appropriate accounting/tax review.

## Current scope and limitations

| Capability | Current prototype scope |
|---|---|
| Android app | Implemented |
| Gemini Live audio session | Connected through FastAPI WebSocket |
| English / Hindi voice session selection | Implemented |
| Transaction draft and explicit save confirmation | Prototype application-side workflow |
| Local ledger persistence | Implemented on device |
| Daily Briefing and English/Hindi TTS | Implemented using local ledger calculations |
| Gemini-assisted bill extraction preview | Implemented backend workflow; extraction quality depends on image/API response |
| GST records summary and CSV | Implemented as ledger-based records view |
| GST calculation / return filing | Not implemented |
| UPI intent hand-off | Demo workflow only; payment is not processed or verified |
| Production authentication / cloud ledger sync | Not implemented |
| Autonomous Gemini agent tools for ledger actions | Not implemented |

## Roadmap

- Improve reliability and tests for live audio sessions and reconnect handling.
- Improve transaction parsing, clarification and confirmation for voice-created drafts.
- Add automated tests for ledger calculations and data persistence.
- Improve bill extraction validation and error handling.
- Add secure authentication and a production backend deployment model.
- Expand documentation, setup automation and contributor guidance.

## Contributing

Bug reports, ideas, documentation improvements and code contributions are welcome.

1. Fork the repository.
2. Create a focused branch for your change.
3. Explain the problem and proposed change.
4. Test the change on the relevant Flutter or backend workflow.
5. Open a pull request with a concise description and test notes.

Please do not include API keys, real customer bills, personal information or private financial records in issues or pull requests.

## Maintainer

**Abhisek Jena**  
Creator and maintainer of VaaniSetu AI  
GitHub: [@abhisekjena1](https://github.com/abhisekjena1)

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for details. Third-party packages and services remain subject to their respective licenses and terms.
