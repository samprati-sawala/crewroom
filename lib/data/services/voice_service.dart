import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Cross-platform voice service handling on-device speech-to-text,
/// Gemini WAV audio playback, and on-device TTS fallback.
class VoiceService {
  VoiceService({
    SpeechToText? stt,
    FlutterTts? tts,
    AudioPlayer? audioPlayer,
  })  : _stt = stt ?? SpeechToText(),
        _tts = tts ?? FlutterTts(),
        _player = audioPlayer ?? AudioPlayer();

  final SpeechToText _stt;
  final FlutterTts _tts;
  final AudioPlayer _player;

  bool _sttInitialized = false;
  bool _sttAvailable = false;
  bool _ttsInitialized = false;
  int _speakToken = 0;

  bool get isListening => _stt.isListening;
  bool get sttAvailable => _sttAvailable;

  Future<bool> ensureSpeechReady() async {
    if (_sttInitialized) return _sttAvailable;
    _sttInitialized = true;
    try {
      _sttAvailable = await _stt.initialize(
        onError: (e) => debugPrint('STT error: ${e.errorMsg}'),
      );
    } catch (e) {
      debugPrint('STT unavailable on this platform: $e');
      _sttAvailable = false;
    }
    return _sttAvailable;
  }

  Future<void> startListening({
    required String localeId,
    required void Function(String text, bool isFinal) onResult,
  }) async {
    final ready = await ensureSpeechReady();
    if (!ready) {
      throw StateError(
        'Microphone speech recognition is not available on this device/browser.',
      );
    }
    await stopSpeaking();
    final normalizedLocale = localeId.replaceAll('-', '_');
    await _stt.listen(
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        localeId: normalizedLocale,
      ),
    );
  }

  Future<void> stopListening() async {
    try {
      if (_stt.isListening) {
        await _stt.stop();
      }
    } catch (e) {
      debugPrint('STT stop error: $e');
    }
  }

  Future<void> playAudioBytes(Uint8List wavBytes) async {
    final myToken = ++_speakToken;
    await _stopOutputs();
    if (myToken != _speakToken) return;

    final done = Completer<void>();
    StreamSubscription<void>? sub;
    sub = _player.onPlayerComplete.listen((_) {
      if (!done.isCompleted) done.complete();
    });

    try {
      await _player.play(BytesSource(wavBytes, mimeType: 'audio/wav'));
      await done.future.timeout(
        const Duration(seconds: 60),
        onTimeout: () {},
      );
    } finally {
      await sub.cancel();
    }
  }

  Future<void> speakWithDeviceTts({
    required String text,
    required String languageCode,
    double pitch = 1.0,
    double rate = 0.5,
  }) async {
    final myToken = ++_speakToken;
    await _stopOutputs();
    if (myToken != _speakToken) return;

    try {
      if (!_ttsInitialized) {
        _ttsInitialized = true;
        await _tts.awaitSpeakCompletion(true);
      }
      await _tts.setLanguage(languageCode);
      await _tts.setPitch(pitch.clamp(0.5, 2.0));
      await _tts.setSpeechRate(rate.clamp(0.25, 1.0));
      if (myToken != _speakToken) return;
      final estimatedMs = (text.length * 65).clamp(2500, 12000);
      await _tts
          .speak(text)
          .timeout(Duration(milliseconds: estimatedMs), onTimeout: () => null);
    } catch (e) {
      debugPrint('Device TTS unavailable: $e');
    }
  }

  Future<void> stopSpeaking() async {
    _speakToken++;
    await _stopOutputs();
  }

  Future<void> _stopOutputs() async {
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await stopListening();
    await stopSpeaking();
    try {
      await _player.dispose();
    } catch (_) {}
  }
}
