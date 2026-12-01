import 'dart:async';

import 'package:chat_with_firebase/features/chat/presentation/bloc/thread/message_thread_event.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/thread/message_thread_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/entities/message.dart';
import '../../../domain/repositories/chat_repository.dart';

class MessageThreadBloc extends Bloc<MessageThreadEvent, MessageThreadState> {
  final ChatRepository _repository;
  StreamSubscription? _messagesSubscription;
  StreamSubscription<bool>? _typingSubscription;

  MessageThreadBloc({required this._repository}) : super(ThreadLoading()) {
    on<SubscribeToMessages>((event, emit) async {
      emit(ThreadLoading());

      await _typingSubscription?.cancel();

      _typingSubscription = _repository
          .getTypingStatus(event.chatId, event.otherUserId)
          .listen((isTyping) {
            add(PeerTypingUpdated(isTyping));
          });

      await emit.forEach<List<MessageEntity>>(
        _repository.getMessagesStream(event.chatId),
        onData: (messages) {
          final currentTyping = state is ThreadLoaded
              ? (state as ThreadLoaded).isPeerTyping
              : false;
          return ThreadLoaded(messages: messages, isPeerTyping: currentTyping);
        },
        onError: (error, stackTrace) {
          final err = error.toString().toLowerCase();
          // Если чат удален в базе, Firestore выдает permission-denied
          if (err.contains('permission-denied') ||
              err.contains('permission_denied')) {
            return ThreadDeleted();
          }
          return ThreadError(error.toString());
        },
      );
    });

    on<PeerTypingUpdated>((event, emit) {
      if (state is ThreadLoaded) {
        emit(
          (state as ThreadLoaded).copyWith(isPeerTyping: event.isPeerTyping),
        );
      }
    });

    on<MessagesUpdated>((event, emit) {
      emit(ThreadLoaded(messages: event.messages));
    });

    on<TypingChanged>((event, emit) async {
      try {
        await _repository.sendTypingStatus(
          event.chatId,
          event.userId,
          event.isTyping,
        );
      } catch (_) {
        // Ошибки фонового тайпинга можно игнорировать
      }
    });

    on<SendTextMessage>((event, emit) async {
      final tempId = const Uuid().v4();
      final pendingMessage = MessageEntity(
        id: tempId,
        chatId: event.chatId,
        senderId: event.senderId,
        text: event.text,
        type: MessageType.text,
        status: MessageStatus.sent,
        timestamp: DateTime.now(),
      );

      if (state is ThreadLoaded) {
        final current = (state as ThreadLoaded).messages;
        emit((state as ThreadLoaded).copyWith(
          messages: [pendingMessage, ...current],
        ));
      }

      try {
        // Отправляем в репозиторий
        await _repository.sendMessage(
          event.chatId,
          pendingMessage.copyWith(status: MessageStatus.sent),
        );
      } catch (_) {
        // В случае сбоя сети помечаем как error
        if (state is ThreadLoaded) {
          final updated = (state as ThreadLoaded).messages.map((m) {
            return m.id == tempId ? m.copyWith(status: MessageStatus.error) : m;
          }).toList();
          emit((state as ThreadLoaded).copyWith(messages: updated));
        }
      }
    });
  }

  @override
  Future<void> close() {
    _messagesSubscription?.cancel();
    return super.close();
  }
}
