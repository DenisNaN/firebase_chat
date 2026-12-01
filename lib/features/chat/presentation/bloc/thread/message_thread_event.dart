import 'package:chat_with_firebase/features/chat/domain/entities/message.dart';
import 'package:equatable/equatable.dart';

abstract class MessageThreadEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class SubscribeToMessages extends MessageThreadEvent {
  final String chatId;
  final String otherUserId;
  final String currentUserId;

  SubscribeToMessages(this.chatId, this.otherUserId, this.currentUserId);

  @override
  List<Object?> get props => [chatId];
}

class MessagesUpdated extends MessageThreadEvent {
  final List<MessageEntity> messages;

  MessagesUpdated(this.messages);

  @override
  List<Object?> get props => [messages];
}

class SendTextMessage extends MessageThreadEvent {
  final String text;
  final String senderId;
  final String chatId;

  SendTextMessage({
    required this.text,
    required this.senderId,
    required this.chatId,
  });
}

class RetrySendMessage extends MessageThreadEvent {
  final MessageEntity message;

  RetrySendMessage(this.message);

  @override
  List<Object?> get props => [message];
}

class TypingChanged extends MessageThreadEvent {
  final String chatId;
  final String userId;
  final bool isTyping;

  TypingChanged(this.chatId, this.userId, this.isTyping);
}

class PeerTypingUpdated extends MessageThreadEvent {
  final bool isPeerTyping;

  PeerTypingUpdated(this.isPeerTyping);
}

