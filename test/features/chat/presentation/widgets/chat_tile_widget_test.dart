import 'dart:async';
import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/features/chat/domain/entities/chat_entity.dart';
import 'package:chat_with_firebase/features/chat/domain/entities/message.dart';
import 'package:chat_with_firebase/features/chat/domain/repositories/chat_repository.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/chat_tile_widget.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockFirebaseDatabase extends Mock implements FirebaseDatabase {}
class MockDatabaseReference extends Mock implements DatabaseReference {}
class MockDatabaseEvent extends Mock implements DatabaseEvent {}
class MockDataSnapshot extends Mock implements DataSnapshot {}
class MockChatRepository extends Mock implements ChatRepository {}

void main() {
  late MockFirebaseDatabase mockDb;
  late MockDatabaseReference mockRef;
  late MockChatRepository mockChatRepository;
  late StreamController<DatabaseEvent> presenceStreamController;

  setUp(() {
    mockDb = MockFirebaseDatabase();
    mockRef = MockDatabaseReference();
    mockChatRepository = MockChatRepository();
    presenceStreamController = StreamController<DatabaseEvent>.broadcast();

    when(() => mockDb.ref(any())).thenReturn(mockRef);
    when(() => mockRef.onValue).thenAnswer((_) => presenceStreamController.stream);

    if (getIt.isRegistered<FirebaseDatabase>()) getIt.unregister<FirebaseDatabase>();
    if (getIt.isRegistered<ChatRepository>()) getIt.unregister<ChatRepository>();

    getIt.registerSingleton<FirebaseDatabase>(mockDb);
    getIt.registerSingleton<ChatRepository>(mockChatRepository);
  });

  tearDown(() {
    presenceStreamController.close();
  });

  final testChat = ChatEntity(
    id: 'chat_1',
    peerId: 'peer_1',
    peerName: 'Дмитрий',
    peerAvatar: '',
    participants: const ['me', 'peer_1'],
    updatedAt: DateTime.now(),
    unreadCount: 3,
    lastMessage: MessageEntity(
      id: 'm1',
      chatId: 'chat_1',
      senderId: 'peer_1',
      text: 'Встреча в силе?',
      timestamp: DateTime.now(),
    ),
  );

  Widget buildTile({required ChatEntity chat, bool isPinned = false, VoidCallback? onTap}) {
    return MaterialApp(
      home: Scaffold(
        body: ChatTileWidget(
          chat: chat,
          isPinned: isPinned,
          onTap: onTap ?? () {},
        ),
      ),
    );
  }

  group('ChatTileWidget Tests', () {
    testWidgets('отображает имя, последнее сообщение и бейдж непрочитанных', (tester) async {
      await tester.pumpWidget(buildTile(chat: testChat));

      expect(find.text('Дмитрий'), findsOneWidget);
      expect(find.text('Встреча в силе?'), findsOneWidget);
      expect(find.text('3'), findsOneWidget); // Unread badge
      expect(find.text('Д'), findsOneWidget); // Первая буква в CircleAvatar
    });

    testWidgets('вызывает onTap при клике на элемент списка', (tester) async {
      var tapped = false;

      await tester.pumpWidget(buildTile(
        chat: testChat,
        onTap: () => tapped = true,
      ));

      await tester.tap(find.byType(ListTile));
      await tester.pump();

      expect(tapped, isTrue);
    });

    testWidgets('отображает зеленый индикатор онлайна, когда RTDB возвращает isOnline: true', (tester) async {
      final mockEvent = MockDatabaseEvent();
      final mockSnapshot = MockDataSnapshot();

      when(() => mockSnapshot.value).thenReturn({'isOnline': true});
      when(() => mockEvent.snapshot).thenReturn(mockSnapshot);

      await tester.pumpWidget(buildTile(chat: testChat));

      presenceStreamController.add(mockEvent);
      await tester.pump();

      // Находим индикатор с зеленым цветом 0xFF34C759
      final greenDot = find.byWidgetPredicate((widget) {
        if (widget is Container && widget.decoration is BoxDecoration) {
          final box = widget.decoration as BoxDecoration;
          return box.color == const Color(0xFF34C759);
        }
        return false;
      });

      expect(greenDot, findsOneWidget);
    });
  });
}