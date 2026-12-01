import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late MockFirebaseAuth mockAuth;
  late ChatRepositoryImpl repository;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    mockAuth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'user_1', displayName: 'Тестер'),
    );

    if (getIt.isRegistered<FirebaseAuth>()) {
      getIt.unregister<FirebaseAuth>();
    }
    getIt.registerSingleton<FirebaseAuth>(mockAuth);

    repository = ChatRepositoryImpl(
      firestore: fakeFirestore,
      firebaseAuth: mockAuth,
    );
  });

  group('ChatRepositoryImpl', () {
    test('sendTypingStatus обновляет поле typing в документе чата', () async {
      // Явно указываем <String, dynamic> для всех вложенных Map
      await fakeFirestore.collection('chats').doc('chat_1').set(<String, dynamic>{
        'typing': <String, dynamic>{},
      });

      await repository.sendTypingStatus('chat_1', 'user_1', true);

      final snapshot = await fakeFirestore.collection('chats').doc('chat_1').get();

      // Безопасное чтение мапы
      final data = snapshot.data();
      expect(data, isNotNull);

      final rawTyping = data!['typing'];
      final typingMap = rawTyping != null ? Map<String, dynamic>.from(rawTyping as Map) : null;

      expect(typingMap, isNotNull);
      expect(typingMap!['user_1'], isTrue);
    });

    test('getTypingStatus возвращает статус собеседника через Stream', () async {
      await fakeFirestore.collection('chats').doc('chat_1').set({
        'typing': <String, dynamic>{'user_2': true}
      });

      final stream = repository.getTypingStatus('chat_1', 'user_2');

      expect(await stream.first, isTrue);
    });

    test('hideChatForUser удаляет пользователя из списка participants', () async {
      await fakeFirestore.collection('chats').doc('chat_1').set({
        'participants': ['user_1', 'user_2'],
      });

      await repository.hideChatForUser(chatId: 'chat_1', userId: 'user_1');

      final doc = await fakeFirestore.collection('chats').doc('chat_1').get();
      final participants = List<String>.from(doc.data()?['participants'] ?? []);

      expect(participants.contains('user_1'), isFalse);
      expect(participants.contains('user_2'), isTrue);
    });

    test('createGroupChat создает документ группы и системное сообщение', () async {
      final chatId = await repository.createGroupChat(
        groupName: 'Разработчики',
        memberUserIds: ['user_2', 'user_3'],
      );

      final chatDoc = await fakeFirestore.collection('chats').doc(chatId).get();
      expect(chatDoc.exists, isTrue);
      expect(chatDoc.data()?['isGroup'], isTrue);
      expect(chatDoc.data()?['groupName'], equals('Разработчики'));

      final messagesSnapshot = await chatDoc.reference.collection('messages').get();
      expect(messagesSnapshot.docs.length, equals(1));
      expect(messagesSnapshot.docs.first.data()['senderId'], equals('system'));
    });

    test('deleteChat удаляет все сообщения и сам чат', () async {
      final chatRef = fakeFirestore.collection('chats').doc('chat_to_delete');
      await chatRef.set({'name': 'Test'});
      await chatRef.collection('messages').add({'text': 'Hello'});

      await repository.deleteChat('chat_to_delete');

      final chatDoc = await chatRef.get();
      final messagesDoc = await chatRef.collection('messages').get();

      expect(chatDoc.exists, isFalse);
      expect(messagesDoc.docs.isEmpty, isTrue);
    });
  });
}