import 'package:equatable/equatable.dart';

abstract class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

class SubscribeToChat extends ChatEvent {
  final String userId;

  const SubscribeToChat(this.userId);

  @override
  List<Object?> get props => [userId];
}

class SearchChats extends ChatEvent {
  final String query;

  const SearchChats(this.query);

  @override
  List<Object?> get props => [query];
}

class DeleteChatRequested extends ChatEvent {
  final String chatId;

  const DeleteChatRequested(this.chatId);

  @override
  List<Object?> get props => [chatId];
}

class CreateGroupChatEvent extends ChatEvent {
  final String groupName;
  final List<String> selectedUserIds;

  const CreateGroupChatEvent({
    required this.groupName,
    required this.selectedUserIds,
  });

  @override
  List<Object?> get props => [groupName, selectedUserIds];
}