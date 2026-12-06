import 'dart:async';

import 'dart:convert';

import 'dart:typed_data';

import 'package:audio_stream_player/audio_stream_player.dart';

import 'package:record/record.dart';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Gemini Live audio bridge. Uses half-duplex turn-taking initially:

/// pause microphone capture while Gemini audio plays to prevent speaker echo.

class GeminiLiveService {
  WebSocketChannel? _channel;

  AudioRecorder? _recorder;

  AudioStreamPlayer? _player;

  StreamSubscription<Uint8List>? _microphoneSubscription;

  StreamSubscription<dynamic>? _socketSubscription;

  bool _connected = false;

  bool _microphoneRunning = false;

  bool _playerStartedForTurn = false;

  bool _closing = false;

  String _inputTranscriptBuffer = '';

  String _outputTranscriptBuffer = '';

  bool get isConnected => _connected;

  void Function(String text)? onInputTranscript;

  void Function(String text)? onOutputTranscript;

  void Function(String message)? onStatus;

  void Function(String message)? onError;

  Future<void> connect(
      {required String backendUrl, required String language}) async {
    if (_connected) return;

    _closing = false;

    _recorder = AudioRecorder();

    try {
      final permitted = await _recorder!.hasPermission();

      if (!permitted) {
        throw Exception('Microphone permission was denied.');
      }

      _player = await AudioStreamPlayer.create(
        sampleRate: 24000,
        channels: 1,
        format: PcmFormat.s16le,
      );

      final baseUri = Uri.parse(backendUrl);
      final query = Map<String, String>.from(baseUri.queryParameters);
      query['language'] = language == 'hi_IN' ? 'hi_IN' : 'en_IN';
      _channel =
          WebSocketChannel.connect(baseUri.replace(queryParameters: query));

      await _channel!.ready;

      _connected = true;

      _socketSubscription = _channel!.stream.listen(
        (event) async {
          try {
            final message = jsonDecode(event as String) as Map<String, dynamic>;

            switch (message['type']) {
              case 'status':
                onStatus?.call(message['message']?.toString() ?? 'Connected');

                break;

              case 'input_transcript':
                _inputTranscriptBuffer += message['text']?.toString() ?? '';

                if (message['finished'] == true) {
                  final text = _inputTranscriptBuffer.trim();

                  _inputTranscriptBuffer = '';

                  if (text.isNotEmpty) onInputTranscript?.call(text);
                }

                break;

              case 'output_transcript':
                _outputTranscriptBuffer += message['text']?.toString() ?? '';

                if (message['finished'] == true) {
                  final text = _outputTranscriptBuffer.trim();

                  _outputTranscriptBuffer = '';

                  if (text.isNotEmpty) onOutputTranscript?.call(text);
                }

                break;

              case 'audio':
                final encoded = message['data']?.toString() ?? '';

                if (encoded.isNotEmpty) {
                  await _pauseMicrophone();

                  if (!_playerStartedForTurn) {
                    await _player!.play();

                    _playerStartedForTurn = true;
                  }

                  await _player!.feed(base64Decode(encoded));
                }

                break;

              case 'turn_complete':
                if (_playerStartedForTurn) {
                  await _player!.endOfStream();

                  _playerStartedForTurn = false;
                }

                // Flush any transcript text if the SDK did not mark its

                // final transcription chunk as finished.

                final output = _outputTranscriptBuffer.trim();

                _outputTranscriptBuffer = '';

                if (output.isNotEmpty) onOutputTranscript?.call(output);

                final input = _inputTranscriptBuffer.trim();

                _inputTranscriptBuffer = '';

                if (input.isNotEmpty) onInputTranscript?.call(input);

                await _resumeMicrophone();

                onStatus?.call('Gemini finished speaking. Your turn.');

                break;

              case 'interrupted':
                await _player?.stop();

                _playerStartedForTurn = false;

                _outputTranscriptBuffer = '';

                await _resumeMicrophone();

                break;

              case 'error':
                onError?.call(
                  message['message']?.toString() ?? 'Gemini Live error',
                );

                break;
            }
          } catch (error) {
            onError?.call('Live audio handling error: $error');
          }
        },
        onError: (error) {
          _connected = false;

          onError?.call('WebSocket error: $error');
        },
        onDone: () {
          _connected = false;

          onStatus?.call('Gemini Live disconnected');
        },
      );

      await _startMicrophone();

      onStatus?.call('Connected. Speak naturally.');
    } catch (_) {
      await disconnect();

      rethrow;
    }
  }

  Future<void> _startMicrophone() async {
    if (!_connected || _microphoneRunning || _closing) return;

    final stream = await _recorder!.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
        echoCancel: true,
        noiseSuppress: true,
        autoGain: true,
      ),
    );

    _microphoneRunning = true;

    _microphoneSubscription = stream.listen(
      (chunk) {
        if (!_connected || !_microphoneRunning || chunk.isEmpty) return;

        _channel?.sink.add(jsonEncode({
          'type': 'audio',
          'data': base64Encode(chunk),
        }));
      },
      onError: (error) => onError?.call('Microphone error: $error'),
    );
  }

  Future<void> _pauseMicrophone() async {
    if (!_microphoneRunning) return;

    _microphoneRunning = false;

    await _microphoneSubscription?.cancel();

    _microphoneSubscription = null;

    try {
      await _recorder?.stop();
    } catch (_) {}
  }

  Future<void> _resumeMicrophone() async {
    if (!_connected || _closing || _microphoneRunning) return;

    try {
      await _startMicrophone();
    } catch (error) {
      onError?.call('Could not restart microphone: $error');
    }
  }

  Future<void> sendText(String text) async {
    if (!_connected || text.trim().isEmpty) return;

    _channel?.sink.add(jsonEncode({
      'type': 'text',
      'text': text.trim(),
    }));
  }

  Future<void> disconnect() async {
    _closing = true;

    _connected = false;

    await _microphoneSubscription?.cancel();

    _microphoneSubscription = null;

    _microphoneRunning = false;

    try {
      await _recorder?.stop();
    } catch (_) {}

    try {
      _channel?.sink.add(jsonEncode({'type': 'stop'}));

      await _channel?.sink.close();
    } catch (_) {}

    await _socketSubscription?.cancel();

    _socketSubscription = null;

    try {
      if (_playerStartedForTurn) {
        await _player?.stop();
      }

      await _player?.dispose();
    } catch (_) {}

    _player = null;

    _playerStartedForTurn = false;

    try {
      await _recorder?.dispose();
    } catch (_) {}

    _recorder = null;

    _channel = null;

    _inputTranscriptBuffer = '';

    _outputTranscriptBuffer = '';
  }
}
