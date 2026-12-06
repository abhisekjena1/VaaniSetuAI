import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Device speech recognition and TTS adapter for the demonstration prototype.
/// Gemini Live will be integrated through a secure backend in a later milestone.
class VoiceService {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  Future<bool> initialize() async => _speech.initialize(
        onStatus: (_) {},
        onError: (_) {},
      );

  bool get isListening => _speech.isListening;

  Future<void> listen({
    required void Function(String text, bool finalResult) onResult,
    String localeId = 'en_IN',
  }) async {
    await _speech.listen(
      localeId: localeId == 'hi_IN' ? 'hi_IN' : 'en_IN',
      listenMode: ListenMode.dictation,
      partialResults: true,
      onResult: (result) => onResult(
        result.recognizedWords,
        result.finalResult,
      ),
    );
  }

  Future<void> stop() => _speech.stop();

  Future<bool> speak(String text, {String localeId = 'en_IN'}) async {
    final requested = localeId == 'hi_IN' ? 'hi-IN' : 'en-IN';
    var selected = requested;
    try {
      final available = await _tts.isLanguageAvailable(requested);
      if (available != true) selected = 'en-IN';
    } catch (_) {
      selected = 'en-IN';
    }
    await _tts.setLanguage(selected);
    await _tts.setSpeechRate(0.48);
    await _tts.speak(text);
    return selected == requested;
  }

  Future<void> dispose() async {
    await _speech.cancel();
    await _tts.stop();
  }
}
