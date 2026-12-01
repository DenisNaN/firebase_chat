import 'package:chat_with_firebase/features/contacts/data/repositories/contacts_repository_impl.dart';
import 'package:chat_with_firebase/features/contacts/domain/entities/contact_entity.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late ContactsRepositoryImpl repository;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    repository = ContactsRepositoryImpl(firestore: fakeFirestore);
  });

  group('ContactsRepositoryImpl - getContactsStream', () {
    test('возвращает список контактов и исключает текущего пользователя', () async {
      const currentUserId = 'user_me';

      // Наполняем фейковую базу пользователями
      await fakeFirestore.collection('users').doc('user_me').set({
        'displayName': 'Текущий Пользователь',
        'email': 'me@test.com',
        'photoUrl': 'https://avatar.me',
        'isOnline': true,
      });

      await fakeFirestore.collection('users').doc('user_1').set({
        'displayName': 'Алексей',
        'email': 'alex@test.com',
        'photoUrl': 'https://avatar.alex',
        'isOnline': true,
      });

      await fakeFirestore.collection('users').doc('user_2').set({
        'displayName': 'Борис',
        'email': 'boris@test.com',
        'photoUrl': 'https://avatar.boris',
        'isOnline': false,
      });

      final stream = repository.getContactsStream(currentUserId);
      final contacts = await stream.first;

      // Должно вернуться 2 контакта (себя отфильтровали)
      expect(contacts.length, equals(2));
      expect(contacts.any((c) => c.id == currentUserId), isFalse);
      expect(contacts.map((c) => c.id), containsAll(['user_1', 'user_2']));
    });

    test('возвращает пустой список, если кроме текущего пользователя никого нет', () async {
      const currentUserId = 'user_me';

      await fakeFirestore.collection('users').doc(currentUserId).set({
        'displayName': 'Одинокий Пользователь',
        'email': 'alone@test.com',
      });

      final stream = repository.getContactsStream(currentUserId);
      final contacts = await stream.first;

      expect(contacts, isEmpty);
    });
  });

  group('ContactsRepositoryImpl - getOrCreateDirectChat', () {
    const currentUserId = 'user_me';
    const currentUserName = 'Мое Имя';
    const currentUserAvatar = 'https://my.avatar';

    final testPeer = ContactEntity(
      id: 'peer_1',
      name: 'Собеседник',
      email: 'peer@test.com',
      avatarUrl: 'https://peer.avatar',
      isOnline: true,
    );

    test('возвращает id существующего чата, если диалог уже создан', () async {
      // Предварительно создаем чат между user_me и peer_1
      final existingChatDoc = await fakeFirestore.collection('chats').add({
        'isGroup': false,
        'participants': [currentUserId, testPeer.id],
      });

      final chatId = await repository.getOrCreateDirectChat(
        currentUserId: currentUserId,
        currentUserName: currentUserName,
        currentUserAvatar: currentUserAvatar,
        peer: testPeer,
      );

      // Должен вернуть id существующего документа
      expect(chatId, equals(existingChatDoc.id));

      // Проверяем, что новый чат не был создан
      final allChats = await fakeFirestore.collection('chats').get();
      expect(allChats.docs.length, equals(1));
    });

    test('не возвращает групповой чат, даже если в нем есть оба участника', () async {
      // Создаем групповой чат с этими участниками
      await fakeFirestore.collection('chats').add({
        'isGroup': true,
        'participants': [currentUserId, testPeer.id],
      });

      final newChatId = await repository.getOrCreateDirectChat(
        currentUserId: currentUserId,
        currentUserName: currentUserName,
        currentUserAvatar: currentUserAvatar,
        peer: testPeer,
      );

      final allChats = await fakeFirestore.collection('chats').get();
      // Должно быть 2 чата: старая группа и новый прямой диалог
      expect(allChats.docs.length, equals(2));
      expect(newChatId, isNotEmpty);
    });

    test('создает новый чат с корректной схемой данных, если диалог отсутствует', () async {
      final newChatId = await repository.getOrCreateDirectChat(
        currentUserId: currentUserId,
        currentUserName: currentUserName,
        currentUserAvatar: currentUserAvatar,
        peer: testPeer,
      );

      expect(newChatId, isNotEmpty);

      // Проверяем сохраненные данные в Firestore
      final chatSnapshot = await fakeFirestore.collection('chats').doc(newChatId).get();
      expect(chatSnapshot.exists, isTrue);

      final data = chatSnapshot.data()!;
      expect(data['isGroup'], isFalse);
      expect(data['participants'], equals([currentUserId, testPeer.id]));

      // Проверяем participantsData
      final participantsData = data['participantsData'] as Map<String, dynamic>;
      expect(participantsData[currentUserId]['name'], equals(currentUserName));
      expect(participantsData[currentUserId]['avatar'], equals(currentUserAvatar));
      expect(participantsData[testPeer.id]['name'], equals(testPeer.name));
      expect(participantsData[testPeer.id]['avatar'], equals(testPeer.avatarUrl));

      // Проверяем unreadCounts и typing
      expect(data['unreadCounts'], equals({currentUserId: 0, testPeer.id: 0}));
      expect(data['typing'], equals({currentUserId: false, testPeer.id: false}));
      expect(data['pinnedBy'], isEmpty);
      expect(data['lastMessage'], isNull);
    });
  });
}