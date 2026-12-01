import 'dart:isolate';

import 'package:chat_with_firebase/features/chat/domain/entities/chat_entity.dart';
import 'package:chat_with_firebase/features/chat/domain/repositories/chat_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'chat_event.dart';
import 'chat_state.dart';

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final ChatRepository _repository;

  ChatBloc({required this._repository})
      : super(ChatInitial()) {
    on<SubscribeToChat>(_onSubscribeToChat);
    on<SearchChats>(_onSearchChats);
    on<DeleteChatRequested>(_onDeleteChatRequested);
    on<CreateGroupChatEvent>(_onCreateGroupChatEvent);
  }

  Future<void> _onSubscribeToChat(SubscribeToChat event,
      Emitter<ChatState> emit,) async {
    emit(ChatLoading());

    await emit.forEach<List<ChatEntity>>(
      _repository.getChatsStream(event.userId),
      onData: (chats) {
        final currentQuery =
        state is ChatLoaded ? (state as ChatLoaded).searchQuery : '';

        return ChatLoaded(
          chats: chats,
          filteredChats: _runFilter({
            'chats': chats,
            'query': currentQuery,
          }),
          searchQuery: currentQuery,
        );
      },
      onError: (error, _) => ChatError(error.toString()),
    );
  }

  void _onSearchChats(SearchChats event,
      Emitter<ChatState> emit,) async {
    final currentState = state;
    if (currentState is ChatLoaded) {
      final query = event.query.trim();

      final filtered = await Isolate.run(() => _runFilter({
        'chats': currentState.chats,
        'query': query,
      }));

      emit(currentState.copyWith(
        filteredChats: filtered,
        searchQuery: query,
      ));
    }
  }

  static List<ChatEntity> _runFilter(Map<String, dynamic> params) {
    final chats = params['chats'] as List<ChatEntity>;
    final query = params['query'] as String;

    if (query.isEmpty) return chats;
    final lowerQuery = query.toLowerCase();

    return chats.where((chat) {
      final nameMatches = chat.peerName.toLowerCase().contains(lowerQuery);
      final lastMsgMatches =
          chat.lastMessage?.text.toLowerCase().contains(lowerQuery) ?? false;
      return nameMatches || lastMsgMatches;
    }).toList();
  }

  Future<void> _onDeleteChatRequested(DeleteChatRequested event,
      Emitter<ChatState> emit,) async {
    try {
      await _repository.deleteChat(event.chatId);
    } catch (e) {
      emit(ChatError("Не удалось удалить чат: $e"));
    }
  }

  Future<void> _onCreateGroupChatEvent(CreateGroupChatEvent event,
      Emitter<ChatState> emit) async {
    try {
      await _repository.createGroupChat(
        groupName: event.groupName,
        memberUserIds: event.selectedUserIds,
      );
      // При необходимости можно эмитить состояние успеха перехода к чату
    } catch (e) {
      emit(ChatError(e.toString()));
    }
  }
}