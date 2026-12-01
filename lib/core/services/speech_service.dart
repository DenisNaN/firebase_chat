import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

class SpeechService {
  final SpeechToText _speech = SpeechToText();
  bool _isInitialized = false;

  bool get isListening => _speech.isListening;
  bool get isAvailable => _isInitialized;

  /// Инициализация движка распознавания
  Future<bool> init({
    Function(SpeechRecognitionError)? onError,
    Function(String)? onStatus,
  }) async {
    if (_isInitialized) return true;

    _isInitialized = await _speech.initialize(
      onError: (val) {
        debugPrint('Speech error: ${val.errorMsg}');
        onError?.call(val);
      },
      onStatus: (val) {
        debugPrint('Speech status: $val');
        onStatus?.call(val);
      },
    );

    return _isInitialized;
  }

  /// Старт прослушивания
  Future<void> startListening({
    required Function(String recognizedWords, bool isFinal) onResult,
    String localeId = 'ru_RU', // По умолчанию русский
  }) async {
    if (!_isInitialized) {
      final available = await init();
      if (!available) return;
    }

    await _speech.listen(
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        cancelOnError: true,
        listenMode: ListenMode.dictation,
        partialResults: true, // получать результат по мере произнесения слов
      ),
    );
  }

  /// Остановка прослушивания
  Future<void> stopListening() async {
    if (_speech.isListening) {
      await _speech.stop();
    }
  }

  /// Отмена записи
  Future<void> cancelListening() async {
    if (_speech.isListening) {
      await _speech.cancel();
    }
  }
}