import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/core/network/network_cubit.dart';
import 'package:chat_with_firebase/features/chat/domain/entities/message.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/thread/message_thread_bloc.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/thread/message_thread_event.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/thread/message_thread_state.dart';
import 'package:chat_with_firebase/features/chat/presentation/pages/message_thread_page.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/message_bubble.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockMessageThreadBloc extends MockBloc<MessageThreadEvent, MessageThreadState>
    implements MessageThreadBloc {}
class MockNetworkCubit extends MockCubit<NetworkStatus> implements NetworkCubit {}
class MockFirebaseDatabase extends Mock implements FirebaseDatabase {}
class MockDatabaseReference extends Mock implements DatabaseReference {}
class MockOnDisconnect extends Mock implements OnDisconnect {}

void main() {
  late MockMessageThreadBloc mockThreadBloc;
  late MockNetworkCubit mockNetworkCubit;
  late MockFirebaseDatabase mockDb;
  late MockDatabaseReference mockRef;
  late MockOnDisconnect mockOnDisconnect;

  setUp(() {
    mockThreadBloc = MockMessageThreadBloc();
    mockNetworkCubit = MockNetworkCubit();
    mockDb = MockFirebaseDatabase();
    mockRef = MockDatabaseReference();
    mockOnDisconnect = MockOnDisconnect();

    when(() => mockNetworkCubit.state).thenReturn(NetworkStatus.connected);
    when(() => mockDb.ref(any())).thenReturn(mockRef);
    when(() => mockRef.set(any())).thenAnswer((_) async {});
    when(() => mockRef.remove()).thenAnswer((_) async {});
    when(() => mockRef.onValue).thenAnswer((_) => const Stream.empty());
    when(() => mockRef.onDisconnect()).thenReturn(mockOnDisconnect);
    when(() => mockOnDisconnect.remove()).thenAnswer((_) async {});
    when(() => mockOnDisconnect.cancel()).thenAnswer((_) async {});

    if (getIt.isRegistered<FirebaseDatabase>()) getIt.unregister<FirebaseDatabase>();
    getIt.registerSingleton<FirebaseDatabase>(mockDb);
  });

  Widget buildThreadPage() {
    return MaterialApp(
      home: MultiBlocProvider(
        providers: [
          BlocProvider<MessageThreadBloc>.value(value: mockThreadBloc),
          BlocProvider<NetworkCubit>.value(value: mockNetworkCubit),
        ],
        child: const MessageThreadPage(
          chatId: 'chat_123',
          currentUserId: 'me',
          peerId: 'peer_1',
          peerName: 'Сергей',
          peerAvatar: '',
          isGroup: false,
          participants: ['me', 'peer_1'],
        ),
      ),
    );
  }

  group('MessageThreadPage Tests', () {
    testWidgets('инициализирует страницу и отправляет SubscribeToMessages', (tester) async {
      when(() => mockThreadBloc.state).thenReturn(ThreadLoading());

      await tester.pumpWidget(buildThreadPage());

      verify(() => mockThreadBloc.add(
        SubscribeToMessages('chat_123', 'peer_1', 'me'),
      )).called(1);
    });

    testWidgets('рендерит список сообщений при состоянии ThreadLoaded', (tester) async {
      final messages = [
        MessageEntity(
          id: '1',
          chatId: 'chat_123',
          senderId: 'peer_1',
          text: 'Первое сообщение',
          timestamp: DateTime.now(),
        ),
        MessageEntity(
          id: '2',
          chatId: 'chat_123',
          senderId: 'me',
          text: 'Второе сообщение',
          timestamp: DateTime.now(),
        ),
      ];

      when(() => mockThreadBloc.state).thenReturn(ThreadLoaded(
        messages: messages,
        isPeerTyping: false,
      ));

      await tester.pumpWidget(buildThreadPage());

      expect(find.byType(MessageBubble), findsNWidgets(2));
      expect(find.text('Первое сообщение'), findsOneWidget);
      expect(find.text('Второе сообщение'), findsOneWidget);
      expect(find.text('Сергей'), findsOneWidget); // В заголовке AppBar
    });

    testWidgets('отображает анимацию "печатает...", когда isPeerTyping == true', (tester) async {
      when(() => mockThreadBloc.state).thenReturn(ThreadLoaded(
        messages: [],
        isPeerTyping: true,
      ));

      await tester.pumpWidget(buildThreadPage());
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('печатает...'), findsOneWidget);
    });
  });
}