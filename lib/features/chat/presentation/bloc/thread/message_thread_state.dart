import 'package:chat_with_firebase/features/chat/domain/entities/message.dart';
import 'package:equatable/equatable.dart';

abstract class MessageThreadState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ThreadLoading extends MessageThreadState {}

class ThreadLoaded extends MessageThreadState {
  final List<MessageEntity> messages;
  final bool isPeerTyping;

  ThreadLoaded({required this.messages, this.isPeerTyping = false});

  ThreadLoaded copyWith({
    List<MessageEntity>? messages,
    bool? isPeerTyping,
  }) {
    return ThreadLoaded(
      messages: messages ?? this.messages,
      isPeerTyping: isPeerTyping ?? this.isPeerTyping,
    );
  }

  @override
  List<Object?> get props => [messages, isPeerTyping];
}

class ThreadError extends MessageThreadState {
  final String message;
  ThreadError(this.message);
  @override
  List<Object?> get props => [message];
}

class ThreadDeleted extends MessageThreadState {}