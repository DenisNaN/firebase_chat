import 'package:bloc_test/bloc_test.dart';
import 'package:chat_with_firebase/features/chat/domain/entities/message.dart';
import 'package:chat_with_firebase/features/chat/domain/repositories/chat_repository.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/thread/message_thread_bloc.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/thread/message_thread_event.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/thread/message_thread_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockChatRepository extends Mock implements ChatRepository {}
class FakeMessageEntity extends Fake implements MessageEntity {}

void main() {
  late MockChatRepository mockRepository;

  setUpAll(() {
    registerFallbackValue(FakeMessageEntity());
  });

  setUp(() {
    mockRepository = MockChatRepository();
  });

  group('MessageThreadBloc', () {
    test('начальное состояние — ThreadLoading', () {
      final bloc = MessageThreadBloc(repository: mockRepository);
      expect(bloc.state, isA<ThreadLoading>());
      bloc.close();
    });

    blocTest<MessageThreadBloc, MessageThreadState>(
      'эмитит ThreadLoaded при успешном получении сообщений',
      build: () {
        when(() => mockRepository.getTypingStatus('chat_1', 'user_2'))
            .thenAnswer((_) => Stream.value(false));
        when(() => mockRepository.getMessagesStream('chat_1'))
            .thenAnswer((_) => Stream.value([]));
        return MessageThreadBloc(repository: mockRepository);
      },
      act: (bloc) => bloc.add(SubscribeToMessages(
        'chat_1',
        'user_2',
        'currentUser_3'
      )),
      expect: () => [
        isA<ThreadLoading>(),
        isA<ThreadLoaded>().having((s) => s.messages, 'empty list', isEmpty),
      ],
    );

    blocTest<MessageThreadBloc, MessageThreadState>(
      'эмитит ThreadDeleted если Firestore вернул permission-denied',
      build: () {
        when(() => mockRepository.getTypingStatus('chat_1', 'user_2'))
            .thenAnswer((_) => Stream.value(false));
        when(() => mockRepository.getMessagesStream('chat_1'))
            .thenAnswer((_) => Stream.error(Exception('permission-denied')));
        return MessageThreadBloc(repository: mockRepository);
      },
      act: (bloc) => bloc.add(SubscribeToMessages(
          'chat_1',
          'user_2',
          'currentUser_3'
      )),
      expect: () => [
        isA<ThreadLoading>(),
        isA<ThreadDeleted>(),
      ],
    );

    blocTest<MessageThreadBloc, MessageThreadState>(
      'PeerTypingUpdated обновляет флаг isPeerTyping в ThreadLoaded',
      build: () => MessageThreadBloc(repository: mockRepository),
      seed: () => ThreadLoaded(messages: [], isPeerTyping: false),
      act: (bloc) => bloc.add(PeerTypingUpdated(true)),
      expect: () => [
        ThreadLoaded(messages: [], isPeerTyping: true),
      ],
    );

    blocTest<MessageThreadBloc, MessageThreadState>(
      'SendTextMessage оптимистично добавляет сообщение и вызывает repository.sendMessage',
      build: () {
        when(() => mockRepository.sendMessage(any(), any()))
            .thenAnswer((_) async {});
        return MessageThreadBloc(repository: mockRepository);
      },
      seed: () => ThreadLoaded(messages: [], isPeerTyping: false),
      act: (bloc) => bloc.add(SendTextMessage(
        chatId: 'chat_1',
        senderId: 'me',
        text: 'Привет',
      )),
      expect: () => [
        isA<ThreadLoaded>().having((s) => s.messages.length, 'msg count', 1),
      ],
      verify: (_) {
        verify(() => mockRepository.sendMessage('chat_1', any())).called(1);
      },
    );
  });
}