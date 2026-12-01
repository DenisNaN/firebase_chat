import 'package:chat_with_firebase/features/chat/data/models/chat_model.dart';
import 'package:chat_with_firebase/features/chat/data/models/message_model.dart';
import 'package:chat_with_firebase/features/chat/domain/entities/message.dart';
import 'package:chat_with_firebase/features/contacts/data/models/contact_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
  });

  group('MessageModel', () {
    test('корректно парсится из DocumentSnapshot', () async {
      final docRef = await fakeFirestore.collection('messages').add({
        'chatId': 'chat_1',
        'senderId': 'user_1',
        'senderName': 'Иван',
        'senderAvatar': 'http://avatar.url',
        'text': 'Привет!',
        'type': 'text',
        'status': 'sent',
        'timestamp': Timestamp.fromDate(DateTime(2026, 11, 29, 12, 0)),
      });

      final snapshot = await docRef.get();
      final model = MessageModel.fromFirestore(snapshot);

      expect(model.id, equals(docRef.id));
      expect(model.chatId, equals('chat_1'));
      expect(model.senderId, equals('user_1'));
      expect(model.senderName, equals('Иван'));
      expect(model.text, equals('Привет!'));
      expect(model.type, equals(MessageType.text));
      expect(model.status, equals(MessageStatus.sent));
      expect(model.timestamp.year, equals(2026));
    });

    test('toFirestore возвращает корректную структуру данных', () {
      final model = MessageModel(
        id: 'msg_1',
        chatId: 'chat_1',
        senderId: 'user_1',
        senderName: 'Иван',
        text: 'Тест',
        type: MessageType.image,
        status: MessageStatus.sent,
        timestamp: DateTime.now(),
      );

      final map = model.toFirestore();

      expect(map['chatId'], equals('chat_1'));
      expect(map['senderId'], equals('user_1'));
      expect(map['text'], equals('Тест'));
      expect(map['type'], equals('image'));
      expect(map['status'], equals('sent'));
      expect(map['timestamp'], isA<FieldValue>());
    });
  });

  group('ChatModel', () {
    test('корректно парсится из Firestore с определением собеседника и счетчиков', () async {
      const currentUserId = 'user_me';
      const peerId = 'user_other';

      final docRef = await fakeFirestore.collection('chats').add({
        'participants': [currentUserId, peerId],
        'participantsData': {
          peerId: {
            'name': 'Анна',
            'avatar': 'https://anna.png',
          },
        },
        'unreadCounts': {
          currentUserId: 3,
        },
        'pinnedBy': [currentUserId],
        'isGroup': false,
        'updatedAt': Timestamp.fromDate(DateTime(2026, 11, 29)),
      });

      final snapshot = await docRef.get();
      final chatModel = ChatModel.fromFirestore(snapshot, currentUserId);

      expect(chatModel.id, equals(docRef.id));
      expect(chatModel.peerId, equals(peerId));
      expect(chatModel.peerName, equals('Анна'));
      expect(chatModel.peerAvatar, equals('https://anna.png'));
      expect(chatModel.unreadCount, equals(3));
      expect(chatModel.isPinned, isTrue);
      expect(chatModel.isGroup, isFalse);
    });
  });

  group('ContactModel', () {
    test('корректно парсится из DocumentSnapshot', () async {
      final docRef = await fakeFirestore.collection('users').add({
        'displayName': 'Олег',
        'email': 'oleg@test.com',
        'photoUrl': 'https://photo.url',
        'isOnline': true,
        'statusText': 'в сети',
      });

      final snapshot = await docRef.get();
      final contact = ContactModel.fromFirestore(snapshot);

      expect(contact.id, equals(docRef.id));
      expect(contact.name, equals('Олег'));
      expect(contact.email, equals('oleg@test.com'));
      expect(contact.isOnline, isTrue);
      expect(contact.statusText, equals('в сети'));
    });
  });
}