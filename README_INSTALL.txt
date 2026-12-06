VaaniSetu last-minute Bill Scan + GST demo restore

Replaces ONLY lib/screens/more_screen.dart.
Preserves Home Daily Briefing, Ledger, Reports, Gemini Live, backend, and stored transactions.

What this does:
- Keeps camera/gallery selection with image_picker.
- Makes camera errors visible and provides Gallery fallback instructions.
- Shows the captured bill image even if backend/Gemini is unavailable.
- Attempts Gemini /bill-scan extraction when backend is reachable.
- GST & Business Records always opens from locally stored ledger data, with clear demo label and CSV copy.
- Does not claim GST calculation or filing.

Install:
1. Back up lib/screens/more_screen.dart.
2. Unzip at project root.
3. Run dart format lib/screens/more_screen.dart
4. Run flutter analyze
5. Build APK.

Backend URL constant is currently 192.168.29.221:8000. Change it to current Mac Wi-Fi IP if required.
