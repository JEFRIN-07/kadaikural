
import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

class VoiceService {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _isInitialized = false;
  bool _wakeWordEnabled = false;
  bool _isStartingWakeListener = false;
  bool _isSpeaking = false;

  Timer? _restartTimer;

  Future<void> Function()? _onWakeWordDetected;
  String _wakeLocale = 'en-IN';

  bool get isListening => _speech.isListening;
  bool get isInitialized => _isInitialized;
  bool get isWakeWordEnabled => _wakeWordEnabled;

  // Initialize speech recognition and text-to-speech.
  Future<bool> initialize() async {
    if (_isInitialized) return true;

    try {
      _isInitialized = await _speech.initialize(
        onStatus: _handleSpeechStatus,
        onError: (error) {
          // Speech errors are handled without crashing the app.
          if (_wakeWordEnabled) {
            _scheduleWakeWordRestart();
          }
        },
      );

      if (!_isInitialized) return false;

      await _tts.setSpeechRate(0.45);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);

      return true;
    } catch (e) {
      _isInitialized = false;
      return false;
    }
  }

  // Handle speech recognition status changes.
  void _handleSpeechStatus(String status) {
    if (!_wakeWordEnabled || _isSpeaking) return;

    if (status == 'done' || status == 'notListening') {
      _scheduleWakeWordRestart();
    }
  }

  // Restart wake-word listening after a recognition session ends.
  void _scheduleWakeWordRestart() {
    if (!_wakeWordEnabled || _isSpeaking) return;

    _restartTimer?.cancel();

    _restartTimer = Timer(
      const Duration(milliseconds: 700),
      () async {
        if (!_wakeWordEnabled ||
            _isSpeaking ||
            _speech.isListening ||
            _isStartingWakeListener) {
          return;
        }

        await _listenForWakeWord();
      },
    );
  }

  // Start listening for "Hey Nira".
  Future<bool> startWakeWordListening({
    String localeId = 'en-IN',
    required Future<void> Function() onWakeWordDetected,
  }) async {
    final ready = await initialize();

    if (!ready) return false;

    if (_speech.isListening) {
      await _speech.stop();
    }

    _restartTimer?.cancel();

    _wakeLocale = localeId;
    _onWakeWordDetected = onWakeWordDetected;
    _wakeWordEnabled = true;

    await _listenForWakeWord();

    return true;
  }

  // Listen for the wake phrase.
  Future<void> _listenForWakeWord() async {
    if (!_wakeWordEnabled ||
        !_isInitialized ||
        _speech.isListening ||
        _isStartingWakeListener ||
        _isSpeaking) {
      return;
    }

    _isStartingWakeListener = true;

    try {
      await _speech.listen(
        onResult: (result) async {
          if (!_wakeWordEnabled) return;

          final recognizedText = _normalizeText(
            result.recognizedWords,
          );

          final wakeDetected = RegExp(
            r'\b(?:hey|hi)\s+nira\b',
            caseSensitive: false,
          ).hasMatch(recognizedText);

          if (wakeDetected) {
            await _activateNira();
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: _wakeLocale,
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 3),
          partialResults: true,
          cancelOnError: false,
        ),
      );
    } catch (e) {
      _scheduleWakeWordRestart();
    } finally {
      _isStartingWakeListener = false;
    }
  }

  // Activate NIRA when the wake phrase is detected.
  Future<void> _activateNira() async {
    if (!_wakeWordEnabled) return;

    _wakeWordEnabled = false;
    _restartTimer?.cancel();

    await _speech.stop();

    final callback = _onWakeWordDetected;

    if (callback != null) {
      await callback();
    }
  }

  // Normalize recognized text.
  String _normalizeText(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  // Existing shop-command listening method.
  Future<void> startListening({
    required String localeId,
    required Function(String text, bool isFinal) onResult,
  }) async {
    if (!_isInitialized) {
      final ready = await initialize();
      if (!ready) return;
    }

    _wakeWordEnabled = false;
    _restartTimer?.cancel();

    if (_speech.isListening) {
      await _speech.stop();
    }

    await _speech.listen(
      onResult: (result) {
        onResult(
          result.recognizedWords,
          result.finalResult,
        );
      },
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: false,
      ),
    );
  }

  // Stop all listening modes.
  Future<void> stopListening() async {
    _wakeWordEnabled = false;
    _restartTimer?.cancel();

    if (_speech.isListening) {
      await _speech.stop();
    }
  }

  // Make NIRA speak.
  Future<void> speak(
    String message, {
    String language = 'en-IN',
  }) async {
    try {
      _isSpeaking = true;

      if (_speech.isListening) {
        await _speech.stop();
      }

      await _tts.stop();
      await _tts.setLanguage(language);
      await _tts.speak(message);
    } finally {
      _isSpeaking = false;
    }
  }

  // Available recognition languages on this phone.
  Future<List<LocaleName>> getAvailableLanguages() async {
    if (!_isInitialized) {
      await initialize();
    }

    return await _speech.locales();
  }

  // Dispose resources.
  Future<void> dispose() async {
    _wakeWordEnabled = false;
    _restartTimer?.cancel();

    await _speech.stop();
    await _tts.stop();
  }
}
