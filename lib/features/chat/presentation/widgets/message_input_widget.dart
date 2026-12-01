import 'package:chat_with_firebase/core/network/network_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:speech_to_text/speech_to_text.dart';

class MessageInputWidget extends StatefulWidget {
  final Function(String text) onSendText;
  final Function(bool isTyping) onTypingChanged;
  final VoidCallback onAttachmentTap;
  final VoidCallback onRecordAudio;
  final String localeId;

  const MessageInputWidget({
    super.key,
    required this.onSendText,
    required this.onTypingChanged,
    required this.onAttachmentTap,
    required this.onRecordAudio,
    this.localeId = 'ru_RU',
  });

  @override
  State<MessageInputWidget> createState() => _MessageInputWidgetState();
}

class _MessageInputWidgetState extends State<MessageInputWidget> {
  final TextEditingController _controller = TextEditingController();
  final SpeechToText _speechToText = SpeechToText();

  bool _hasText = false;
  bool _isListening = false;
  bool _speechInitialized = false;
  String _prefixText = '';

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      _speechInitialized = await _speechToText.initialize(
        onError: (error) {
          if (mounted) setState(() => _isListening = false);
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted) setState(() => _isListening = false);
          }
        },
      );
    } catch (_) {
      _speechInitialized = false;
    }
  }

  Future<void> _stopListeningIfActive() async {
    if (_isListening || _speechToText.isListening) {
      await _speechToText.stop();
      if (mounted) {
        setState(() => _isListening = false);
      }
    }
  }

  void _showOfflineSnackBar(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _toggleSpeechRecognition(bool isOffline) async {
    if (isOffline) {
      _showOfflineSnackBar('Распознавание речи недоступно без интернета');
      return;
    }

    // 1. Остановка, если запись уже идет
    if (_isListening) {
      await _stopListeningIfActive();
      return;
    }

    final available = await _speechToText.initialize();
    if (!available) return;

    _prefixText = _controller.text;
    if (_prefixText.isNotEmpty && !_prefixText.endsWith(' ')) {
      _prefixText += ' ';
    }

    setState(() => _isListening = true);

    // 2. Если сервис еще не инициализирован — вызываем initialize()
    // Метод initialize сам запросит системное разрешение у пользователя
    if (!_speechInitialized) {
      _speechInitialized = await _speechToText.initialize(
        onError: (error) {
          if (mounted) {
            setState(() => _isListening = false);
            if (error.errorMsg == 'error_permission') {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Разрешение на микрофон отклонено. Включите его в настройках.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted) setState(() => _isListening = false);
          }
        },
      );
    }

    // 3. Проверяем асинхронный hasPermission с await
    final hasPerm = await _speechToText.hasPermission;
    if (!_speechInitialized || !hasPerm) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Нет доступа к микрофону или распознаванию речи.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    // 4. Подготовка текста
    _prefixText = _controller.text;
    if (_prefixText.isNotEmpty && !_prefixText.endsWith(' ')) {
      _prefixText += ' ';
    }

    setState(() => _isListening = true);

    // 5. Запуск прослушивания
    await _speechToText.listen(
      listenOptions: SpeechListenOptions(
        localeId: widget.localeId,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        cancelOnError: true,
        listenMode: ListenMode.dictation,
        partialResults: true, // получать результат по мере произнесения слов
      ),
      onResult: (result) {
        if (!_isListening) return;

        final recognized = result.recognizedWords;
        final updatedText = '$_prefixText$recognized';

        setState(() {
          _controller.text = updatedText;
          _controller.selection = TextSelection.fromPosition(
            TextPosition(offset: _controller.text.length),
          );
          _hasText = updatedText.trim().isNotEmpty;
        });

        widget.onTypingChanged(_hasText);

        if (result.finalResult && mounted) {
          setState(() => _isListening = false);
        }
      },
    );
  }

  Future<void> _handleSend(bool isOffline) async {
    if (isOffline) {
      _showOfflineSnackBar('Невозможно отправить сообщение в офлайн-режиме');
      return;
    }

    // 1. Если речь все еще активна — жестко отменяем её
    if (_isListening || _speechToText.isListening) {
      await _speechToText.cancel();
      _isListening = false;
    }

    // 2. Сбрасываем префикс, чтобы при запоздалых событиях ничего не восстановилось
    _prefixText = '';

    final text = _controller.text.trim();
    if (text.isEmpty) return;

    // 3. Отправляем сообщение
    widget.onSendText(text);

    // 4. Очищаем контроллер и сбрасываем статус набора текста
    _controller.clear();
    setState(() {
      _hasText = false;
    });
    widget.onTypingChanged(false);
  }

  @override
  void dispose() {
    if (_isListening) {
      _speechToText.stop();
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<NetworkCubit, NetworkStatus>(
  listener: (context, status) {
    if (status == NetworkStatus.disconnected && _isListening) {
      _stopListeningIfActive();
    }
  },
  builder: (context, status) {
    final isOffline = status == NetworkStatus.disconnected;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              icon: Icon(
                  Icons.attach_file_rounded,
                  color: isOffline ? Colors.grey.shade400 : null,
              ),
              onPressed: isOffline
                  ? () => _showOfflineSnackBar('Отправка файлов недоступна без интернета')
                  : (_isListening ? null : widget.onAttachmentTap),
            ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: isOffline
                      ? Colors.grey.shade200
                      : theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: TextField(
                  controller: _controller,
                  enabled: !isOffline,
                  maxLines: 4,
                  minLines: 1,
                  onChanged: (text) {
                    final hasText = text.trim().isNotEmpty;
                    if (hasText != _hasText) {
                      setState(() => _hasText = hasText);
                      widget.onTypingChanged(hasText);
                    }
                  },
                  decoration: InputDecoration(
                    hintText: isOffline
                    ? 'Офлайн (нет сети)...'
                    : _isListening ? 'Слушаю...' : 'Сообщение...',
                    hintStyle: TextStyle(
                      color: isOffline
                          ? Colors.grey
                          : (_isListening ? Colors.redAccent : null),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            if (_hasText && !_isListening)
              IconButton(
                icon: const Icon(Icons.send_rounded, color: Color(0xFF007AFF)),
                onPressed: () => _handleSend(isOffline),
              )
            else
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                decoration: BoxDecoration(
                  color: _isListening
                      ? Colors.redAccent.withValues(alpha: 0.15)
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: Icon(
                    _isListening ? Icons.mic : Icons.mic_rounded,
                    color: isOffline
                        ? Colors.grey.shade400
                        : (_isListening ? Colors.redAccent : const Color(0xFF007AFF)),
                  ),
                  onPressed: () => _toggleSpeechRecognition(isOffline),
                ),
              ),
          ],
        ),
      ),
    );
  },
);
  }
}