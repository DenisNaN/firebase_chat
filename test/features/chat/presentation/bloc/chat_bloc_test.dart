import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:chat_with_firebase/features/chat/domain/entities/chat_entity.dart';
import 'package:chat_with_firebase/features/chat/domain/repositories/chat_repository.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_bloc.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_event.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockChatRepository extends Mock implements ChatRepository {}

void main() {
  late MockChatRepository mockChatRepository;

  final tChat1 = ChatEntity(
    id: '1',
    peerId: 'p1',
    peerName: 'Алексей',
    peerAvatar: '',
    participants: const ['me', 'p1'],
    updatedAt: DateTime.now(),
  );

  final tChat2 = ChatEntity(
    id: '2',
    peerId: 'p2',
    peerName: 'Борис',
    peerAvatar: '',
    participants: const ['me', 'p2'],
    updatedAt: DateTime.now(),
  );

  setUp(() {
    mockChatRepository = MockChatRepository();
  });

  group('ChatBloc', () {
    test('начальное состояние — ChatInitial', () {
      final bloc = ChatBloc(repository: mockChatRepository);
      expect(bloc.state, isA<ChatInitial>());
      bloc.close();
    });

    blocTest<ChatBloc, ChatState>(
      'эмитит [ChatLoading, ChatLoaded] при успешной подписке на чаты',
      build: () {
        when(() => mockChatRepository.getChatsStream('user_1'))
            .thenAnswer((_) => Stream.value([tChat1, tChat2]));
        return ChatBloc(repository: mockChatRepository);
      },
      act: (bloc) => bloc.add(const SubscribeToChat('user_1')),
      expect: () => [
        isA<ChatLoading>(),
        isA<ChatLoaded>()
            .having((s) => s.chats.length, 'chats length', 2)
            .having((s) => s.filteredChats.length, 'filteredChats length', 2),
      ],
    );

    blocTest<ChatBloc, ChatState>(
      'эмитит ChatError, если поток завершился с ошибкой',
      build: () {
        when(() => mockChatRepository.getChatsStream('user_1'))
            .thenAnswer((_) => Stream.error(Exception('Firestore error')));
        return ChatBloc(repository: mockChatRepository);
      },
      act: (bloc) => bloc.add(const SubscribeToChat('user_1')),
      expect: () => [
        isA<ChatLoading>(),
        isA<ChatError>().having((s) => s.message, 'message', contains('Firestore error')),
      ],
    );

    blocTest<ChatBloc, ChatState>(
      'SearchChats корректно фильтрует список чатов по имени собеседника',
      build: () => ChatBloc(repository: mockChatRepository),
      seed: () => ChatLoaded(
        chats: [tChat1, tChat2],
        filteredChats: [tChat1, tChat2],
        searchQuery: '',
      ),
      act: (bloc) => bloc.add(const SearchChats('Алексей')),
      wait: const Duration(milliseconds: 500),
      expect: () => [
        isA<ChatLoaded>()
            .having((s) => s.filteredChats.length, 'filteredChats length', 1)
            .having((s) => s.filteredChats.first.peerName, 'peerName', 'Алексей')
            .having((s) => s.searchQuery, 'query', 'Алексей'),
      ],
    );

    blocTest<ChatBloc, ChatState>(
      'вызывает deleteChat в репозитории при DeleteChatRequested',
      build: () {
        when(() => mockChatRepository.deleteChat('chat_1'))
            .thenAnswer((_) async {});
        return ChatBloc(repository: mockChatRepository);
      },
      act: (bloc) => bloc.add(const DeleteChatRequested('chat_1')),
      verify: (_) {
        verify(() => mockChatRepository.deleteChat('chat_1')).called(1);
      },
    );
  });
}