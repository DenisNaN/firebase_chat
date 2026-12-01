import 'package:chat_with_firebase/features/chat/domain/entities/chat_entity.dart';
import 'package:equatable/equatable.dart';

abstract class ChatState extends Equatable {
  const ChatState();

  @override
  List<Object?> get props => [];
}

class ChatInitial extends ChatState {}

class ChatLoading extends ChatState {}

class ChatLoaded extends ChatState {
  final List<ChatEntity> chats;
  final List<ChatEntity> filteredChats;
  final String searchQuery;

  const ChatLoaded({
    required this.chats,
    required this.filteredChats,
    this.searchQuery = '',
  });

  ChatLoaded copyWith({
    List<ChatEntity>? chats,
    List<ChatEntity>? filteredChats,
    String? searchQuery,
  }) {
    return ChatLoaded(
      chats: chats ?? this.chats,
      filteredChats: filteredChats ?? this.filteredChats,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  @override
  List<Object?> get props => [chats, filteredChats, searchQuery];
}

class ChatError extends ChatState {
  final String message;

  const ChatError(this.message);

  @override
  List<Object?> get props => [message];
}